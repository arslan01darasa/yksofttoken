#!/bin/zsh

set -e

SCRIPT_DIR="${0:A:h}"
cd "$SCRIPT_DIR"

if [[ ! -x "$SCRIPT_DIR/YubiKey UI.app/Contents/MacOS/YubiKey UI" || "$SCRIPT_DIR/yksoft_ui.swift" -nt "$SCRIPT_DIR/YubiKey UI.app/Contents/MacOS/YubiKey UI" ]]; then
  swiftc "$SCRIPT_DIR/yksoft_ui.swift" -framework AppKit -o "$SCRIPT_DIR/YubiKey UI.app/Contents/MacOS/YubiKey UI"
fi

open "$SCRIPT_DIR/YubiKey UI.app"
