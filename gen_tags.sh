#!/bin/bash
#
# ctags 索引生成脚本
#
# 用法:
#   ./gen_tags.sh                 # 在项目根目录运行
#   ./gen_tags.sh /path/to/project # 指定项目目录
#
# 前置条件:
#   - 安装 universal-ctags: brew install universal-ctags
#   - 如果需要更好的 Swift 或项目语言支持，可把 optlib 放在 ~/.ctags.d/*.ctags

set -euo pipefail

CTAGS="/opt/homebrew/bin/ctags"

# 要索引的代码文件后缀。保持源码白名单，避免把资源、配置和编译产物塞进 tags。
INCLUDE_EXTENSIONS=(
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
  py
  rb
  php
  lua
  sh bash zsh fish
)

# 无扩展名但对代码导航有价值的源码/构建脚本。
INCLUDE_NAMES=(
  Makefile
)

# 要排除的目录路径片段。全量扫描时必须过滤这类目录，否则 tags 会很大且杂。
EXCLUDE_PATHS=(
  '*/Pods/*'
  '*/build/*'
  '*/dist/*'
  '*/out/*'
  '*/outputs/*'
  '*/generated/*'
  '*/DerivedData/*'
  '*/node_modules/*'
  '*/.git/*'
  '*/.gradle/*'
  '*/.idea/*'
  '*/.vscode/*'
  '*/.run/*'
  '*/.agent/*'
  '*/.agents/*'
  '*/.ai/*'
  '*/.claude/*'
  '*/.coco/*'
  '*/.codin/*'
  '*/.trae/*'
  '*/.shared_skills/*'
  '*/.iac/*'
  '*/.remoteX/*'
  '*/.alchemist/*'
  '*/.bits/*'
  '*/.ttp/*'
  '*/.jojo/*'
  '*/.seer/*'
  '*/.zhongkui/*'
  '*/.bazel/*'
  '*/bazel-*/*'
  '*/bazel*/*'
  '*/gradle/cache/*'
  '*/gradle/nodeCache/*'
)

# 要排除的文件名模式。
EXCLUDE_NAMES=(
  tags
  '*.mbox*'
  '*.class'
  '*.jar'
  '*.aar'
  '*.apk'
  '*.ap_'
  '*.dex'
  '*.so'
  '*.dylib'
  '*.a'
  '*.o'
  '*.bin'
  '*.zip'
  '*.png'
  '*.jpg'
  '*.jpeg'
  '*.webp'
  '*.gif'
  '*.mp3'
  '*.mp4'
  '*.wav'
  '*.jks'
  '*.keystore'
  '*.lock'
  '*.log'
  '*.iml'
  '*.pb'
  '*.generated.*'
  # '*.xcodeproj'
)

if ! command -v "$CTAGS" &>/dev/null; then
    echo "错误: 未找到 $CTAGS，请先安装: brew install universal-ctags"
    exit 1
fi

PROJECT_DIR="${1:-.}"
TAGS_FILE="${PROJECT_DIR}/tags"

build_find_args() {
    FIND_ARGS=(.)

    FIND_ARGS+=(\()
    local first=1
    for extension in "${INCLUDE_EXTENSIONS[@]}"; do
        if [[ $first -eq 0 ]]; then
            FIND_ARGS+=(-o)
        fi
        FIND_ARGS+=(-name "*.$extension")
        first=0
    done

    for include_name in "${INCLUDE_NAMES[@]}"; do
        if [[ $first -eq 0 ]]; then
            FIND_ARGS+=(-o)
        fi
        FIND_ARGS+=(-name "$include_name")
        first=0
    done
    FIND_ARGS+=(\))

    for exclude_path in "${EXCLUDE_PATHS[@]}"; do
        FIND_ARGS+=(-not -path "$exclude_path")
    done

    for exclude_name in "${EXCLUDE_NAMES[@]}"; do
        FIND_ARGS+=(-not -name "$exclude_name")
    done
}

echo "正在生成 ctags 索引..."
echo "项目目录: $(cd "$PROJECT_DIR" && pwd)"
echo "ctags 版本: $($CTAGS --version | head -1)"

cd "$PROJECT_DIR"
build_find_args

find "${FIND_ARGS[@]}" | "$CTAGS" --excmd=number -L - -o "$TAGS_FILE"

TAG_COUNT=$(wc -l < "$TAGS_FILE" | tr -d ' ')
SWIFT_COUNT=$(grep -c '\.swift' "$TAGS_FILE" || true)

echo "完成！"
echo "  tags 文件: $TAGS_FILE"
echo "  总标签数: $TAG_COUNT"
echo "  Swift 标签数: $SWIFT_COUNT"
