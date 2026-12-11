#!/usr/bin/env bash

# Single instance: avoids starting a second swayidle when the script is run
# manually while the autostart instance is still alive. Two daemons would
# duplicate lock/DPMS/suspend and race each other.
if pgrep -x swayidle >/dev/null 2>&1; then
  exit 0
fi

LOCK_CMD="$HOME/.config/quickshell/scripts/session-lock.sh"

# Defaults (overridden by the Settings panel through idle.conf):
#   IDLE_SCREEN_OFF  seconds before DPMS off (0 = never)
#   IDLE_LOCK        seconds before locking  (0 = never)
#   IDLE_SUSPEND     seconds before suspend  (0 = never)
#   IDLE_LOCK_ON_SUSPEND  1 = lock before sleep
IDLE_SCREEN_OFF=0
IDLE_LOCK=480
IDLE_SUSPEND=900
IDLE_LOCK_ON_SUSPEND=1

CONF="$HOME/.config/quickshell/idle.conf"
if [ -f "$CONF" ]; then
  # shellcheck disable=SC1090
  . "$CONF"
fi

# Caffeine overrides the idle settings for the selected mode.
CAFFEINE_CONF="$HOME/.config/quickshell/caffeine.conf"
CAFFEINE_MODE=off
if [ -f "$CAFFEINE_CONF" ]; then
  # shellcheck disable=SC1090
  . "$CAFFEINE_CONF"
fi

case "${CAFFEINE_MODE:-off}" in
  full)
    # No idle lock, no suspend, no screen off.
    IDLE_SCREEN_OFF=0
    IDLE_LOCK=0
    IDLE_SUSPEND=0
    IDLE_LOCK_ON_SUSPEND=0
    ;;
  lock)
    # Lock is allowed; suspend and screen off are disabled.
    IDLE_SCREEN_OFF=0
    IDLE_SUSPEND=0
    ;;
esac

# In full caffeine there is no reason to keep swayidle running.
if [ "${CAFFEINE_MODE:-off}" = "full" ]; then
  exit 0
fi

ARGS=()
if [ "${IDLE_SCREEN_OFF:-0}" -gt 0 ] 2>/dev/null; then
  ARGS+=(timeout "$IDLE_SCREEN_OFF" "niri msg action power-off-monitors")
  ARGS+=(resume "niri msg action power-on-monitors")
fi
if [ "${IDLE_LOCK:-0}" -gt 0 ] 2>/dev/null; then
  ARGS+=(timeout "$IDLE_LOCK" "setsid -f $LOCK_CMD")
fi
if [ "${IDLE_SUSPEND:-0}" -gt 0 ] 2>/dev/null; then
  ARGS+=(timeout "$IDLE_SUSPEND" "systemctl suspend")
fi
if [ "${IDLE_LOCK_ON_SUSPEND:-0}" = "1" ]; then
  ARGS+=(before-sleep "setsid -f $LOCK_CMD")
fi
ARGS+=(lock "setsid -f $LOCK_CMD")

# NOTE: deliberately no per-command `-w` waiting semantics that block the event
# loop: every command either returns immediately or is detached with setsid.
exec swayidle -w "${ARGS[@]}"
