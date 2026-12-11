#!/usr/bin/env bash
# ============================================================================
# spicetify-watch.sh — toggle live theme reload for Spotify
# ============================================================================
# `spicetify watch -s` reloads the UI through Spotify's remote debugger
# whenever the active theme changes (matugen color.ini / user.css), without
# closing the client afterwards.
#
# The first time it needs the debugger, which means restarting Spotify once
# with `--remote-debugging-port=9222` (spicetify's own restart does not work
# with the system-wide Flatpak).
# ============================================================================

set -uo pipefail

SPICETIFY="$HOME/.spicetify/spicetify"
DEBUG_URL="http://127.0.0.1:9222/json/version"

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send -a Spicetify "Spicetify" "$1" || true
}

start_spotify_with_debugger() {
    notify "Reiniciando Spotify con debugger…"
    pkill -f "/app/extra/share/spotify/spotify" 2>/dev/null || true
    sleep 1
    setsid -f flatpak run com.spotify.Client \
        --remote-debugging-port=9222 "--remote-allow-origins=*" >/dev/null 2>&1
    for _ in $(seq 1 40); do
        curl -sf "$DEBUG_URL" >/dev/null 2>&1 && return 0
        sleep 0.5
    done
    return 1
}

if pgrep -x spicetify >/dev/null 2>&1; then
    pkill -x spicetify 2>/dev/null || true
    notify "Live watch detenido"
    exit 0
fi

if [ ! -x "$SPICETIFY" ]; then
    notify "spicetify no encontrado en ~/.spicetify"
    exit 1
fi

if ! curl -sf "$DEBUG_URL" >/dev/null 2>&1; then
    if ! start_spotify_with_debugger; then
        notify "No se pudo iniciar Spotify con el debugger"
        exit 1
    fi
fi

setsid -f "$SPICETIFY" watch -s >/dev/null 2>&1
notify "Live watch activo"
