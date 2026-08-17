#!/bin/bash
#
# Incrementally refresh ctags entries for a single source file.
#
# This script does NOT rebuild the whole project tags file. It removes stale tag
# entries for one file from the existing tags file, then appends freshly generated
# tags for that file.
#
# Usage:
#   update_tags_for_file.sh /absolute/or/relative/path/to/File.swift [project_root]
#
# Typical VSCode integration passes the current file path as the first argument.
# If project_root is omitted, the script walks upward from the file directory and
# uses the nearest ancestor containing a "tags" file.
#

set -euo pipefail

CTAGS_DEFAULT="/opt/homebrew/bin/ctags"
PYTHON_BIN="${PYTHON_BIN:-python3}"

# Keep this list aligned with gen_tags.sh. Incremental update is normally invoked
# for the current file inside a project that already owns a tags file.
SUPPORTED_EXTENSIONS=(
    swift
    kt kts java aidl
    gradle
    m mm h hh hpp hxx
    c cc cpp cxx
    cmake mk
    proto thrift
    rts
    rs
    go
    js jsx ts tsx
    py
    rb
    php
    lua
    sh bash zsh fish
)

SUPPORTED_NAMES=(
    Makefile
)

usage() {
    cat <<'EOF'
Usage:
  update_tags_for_file.sh /path/to/source/file [project_root]

Examples:
  update_tags_for_file.sh "$PWD/Modules/Foo/Bar.swift"
  update_tags_for_file.sh "$PWD/Modules/Foo/Bar.swift" "$PWD"
EOF
}

log() {
    printf '[tags-update] %s\n' "$*"
}

is_supported_source_file() {
    local file_name="$1"
    local base_name="$(basename "$file_name")"
    local extension="${file_name##*.}"

    for supported_name in "${SUPPORTED_NAMES[@]}"; do
        if [[ "$base_name" == "$supported_name" ]]; then
            return 0
        fi
    done

    if [[ "$file_name" == "$extension" ]]; then
        return 1
    fi

    for supported_extension in "${SUPPORTED_EXTENSIONS[@]}"; do
        if [[ "$extension" == "$supported_extension" ]]; then
            return 0
        fi
    done

    return 1
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage >&2
    exit 2
fi

if [[ -x "$CTAGS_DEFAULT" ]]; then
    CTAGS="$CTAGS_DEFAULT"
elif command -v ctags >/dev/null 2>&1; then
    CTAGS="$(command -v ctags)"
else
    log "error: ctags not found. Install universal-ctags first: brew install universal-ctags" >&2
    exit 1
fi

if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
    log "error: python3 not found" >&2
    exit 1
fi

SOURCE_FILE="$("$PYTHON_BIN" -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1")"

if [[ ! -f "$SOURCE_FILE" ]]; then
    log "skip: file does not exist: $SOURCE_FILE"
    exit 0
fi

if ! is_supported_source_file "$SOURCE_FILE"; then
    log "skip: unsupported file type: $SOURCE_FILE"
    exit 0
fi

if [[ $# -eq 2 ]]; then
    PROJECT_ROOT="$("$PYTHON_BIN" -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$2")"
else
    PROJECT_ROOT=""
    SEARCH_DIR="$(dirname "$SOURCE_FILE")"
    while [[ "$SEARCH_DIR" != "/" ]]; do
        if [[ -f "$SEARCH_DIR/tags" ]]; then
            PROJECT_ROOT="$SEARCH_DIR"
            break
        fi
        SEARCH_DIR="$(dirname "$SEARCH_DIR")"
    done
fi

if [[ -z "$PROJECT_ROOT" || ! -d "$PROJECT_ROOT" ]]; then
    log "error: cannot locate project root. Pass it as the second argument." >&2
    exit 1
fi

TAGS_FILE="$PROJECT_ROOT/tags"
if [[ ! -f "$TAGS_FILE" ]]; then
    log "error: tags file not found: $TAGS_FILE. Run the full generator first." >&2
    exit 1
fi

REL_FILE="$("$PYTHON_BIN" -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$SOURCE_FILE" "$PROJECT_ROOT")"
if [[ "$REL_FILE" == ..* || "$REL_FILE" == /* ]]; then
    log "error: source file is outside project root: $SOURCE_FILE" >&2
    exit 1
fi

TAG_PATH="./$REL_FILE"
LOCK_DIR="$TAGS_FILE.update.lock"

if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    log "skip: another tags update is running"
    exit 0
fi

cleanup() {
    rm -rf "$LOCK_DIR"
    rm -f "${SINGLE_TAGS_FILE:-}" "${TMP_FILE:-}"
}
trap cleanup EXIT

SINGLE_TAGS_FILE="$TAGS_FILE.single.$$"
TMP_FILE="$TAGS_FILE.tmp.$$"

cd "$PROJECT_ROOT"
"$CTAGS" --excmd=number -o "$SINGLE_TAGS_FILE" "$TAG_PATH"

"$PYTHON_BIN" - "$TAGS_FILE" "$TMP_FILE" "$SINGLE_TAGS_FILE" "$REL_FILE" "$TAG_PATH" "$SOURCE_FILE" <<'PY'
import os
import sys

tags_file, tmp_file, single_tags_file, rel_file, tag_path, abs_file = sys.argv[1:]
remove_paths = {rel_file, tag_path, abs_file}

with open(tags_file, "r", encoding="utf-8", errors="ignore") as source, \
     open(tmp_file, "w", encoding="utf-8") as target:
    for line in source:
        if line.startswith("!_TAG_FILE_SORTED\t"):
            target.write("!_TAG_FILE_SORTED\t0\t/0=unsorted, 1=sorted, 2=foldcase/\n")
            continue

        if line.startswith("!"):
            target.write(line)
            continue

        fields = line.split("\t", 2)
        if len(fields) > 1 and fields[1] in remove_paths:
            continue

        target.write(line)

    with open(single_tags_file, "r", encoding="utf-8", errors="ignore") as single_source:
        for line in single_source:
            if line.startswith("!"):
                continue
            target.write(line)

os.replace(tmp_file, tags_file)
PY

rm -f "$SINGLE_TAGS_FILE" "$TMP_FILE"

log "updated: $TAG_PATH"
