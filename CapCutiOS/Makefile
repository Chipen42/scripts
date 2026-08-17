# CapCut iOS CDF shortcuts
#
# Run from the CapCut project root:
#   make -f ~/scripts/capcutios/Makefile <target>
#
# CDF resolves the configured device and bundle id by default. Use DEVICE_ID
# and BUNDLE_ID only for one-off overrides.

CDF          ?= cdf
DEVICE       ?=
DEVICE_ID    ?= $(DEVICE)
BUNDLE_ID    ?=
APP_PATH     ?=
BUILD_ARGS   ?=
LAUNCH_ARGS  ?= --skip-assert true
INSTALL_ARGS ?= --launch
LOG_FROM     ?= -10m
LOG_ARGS     ?=

CDF_TARGET_ARGS = $(if $(strip $(DEVICE_ID)),--device-id "$(DEVICE_ID)") \
                  $(if $(strip $(BUNDLE_ID)),--bundle-id "$(BUNDLE_ID)")
CDF_IOS = $(CDF) ios $(CDF_TARGET_ARGS)

.DEFAULT_GOAL := help

.PHONY: help build buildonly install launch attach debug log status stop prepare

help:
	@printf '%s\n' \
		'CapCut iOS targets:' \
		'  build       build + install + launch (without LLDB attach)' \
		'  buildonly   compile only (cdf ios build --mini)' \
		'  install     reinstall APP_PATH and launch it (may replace app data)' \
		'  launch      relaunch the installed app' \
		'  attach      build + install + launch + LLDB attach' \
		'  debug       alias of attach' \
		'  log         query recent alog events (default: last 10 minutes)' \
		'  status      verify device/app and report whether it is running' \
		'  stop        terminate the configured app' \
		'  prepare     bootstrap CDF iOS tooling' \
		'' \
		'One-off target override:' \
		'  make -f ~/scripts/capcutios/Makefile status DEVICE_ID=<udid> BUNDLE_ID=<id>' \
		'' \
		'Optional arguments:' \
		'  BUILD_ARGS=--air' \
		'  LAUNCH_ARGS="--env KEY=VALUE"' \
		'  LOG_FROM=-1h LOG_ARGS="bdalog.tag AIGC"'

build:
	@$(CDF_IOS) build --no-attach $(BUILD_ARGS)

buildonly:
	@$(CDF_IOS) build --mini $(BUILD_ARGS)

install:
	@[ -n "$(strip $(APP_PATH))" ] || { \
		printf '%s\n' 'APP_PATH is required, for example:'; \
		printf '%s\n' '  make -f ~/scripts/capcutios/Makefile install APP_PATH=/path/to/CapCut.app'; \
		exit 2; \
	}
	@$(CDF_IOS) plugin app-manager install "$(APP_PATH)" $(INSTALL_ARGS)

launch:
	@$(CDF_IOS) launch --relaunch $(LAUNCH_ARGS)

attach:
	@$(CDF_IOS) build --attach $(BUILD_ARGS)

debug: attach

log:
	@$(CDF_IOS) trace alog --from-time "$(LOG_FROM)" $(LOG_ARGS)

status:
	@$(CDF_IOS) launch --dry

stop:
	@$(CDF_IOS) plugin app-manager terminate

prepare:
	@$(CDF) ios prepare
