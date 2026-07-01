#!/bin/zsh

set -e

TOKEN_NAME="${YKSOFT_TOKEN:-default}"
STATIC_CODE="cccccbkedhvtgrrfrkbcblvjuhiuetbuvuchkvtukvnn"
COUNTDOWN_SECONDS=5
PRESS_RETURN=1
SCRIPT_DIR="${0:A:h}"

cd "$SCRIPT_DIR"

clear
echo "yksoft runner"
echo "============="
echo

echo "Using saved code"
echo

echo "$STATIC_CODE"
echo

if command -v pbcopy >/dev/null 2>&1; then
  printf "%s" "$STATIC_CODE" | pbcopy
  echo "Copied output to clipboard."
  echo
fi

echo "Click the OTP/YubiKey field now."
echo "This will type the code like a YubiKey in $COUNTDOWN_SECONDS seconds."
echo

while (( COUNTDOWN_SECONDS > 0 )); do
  echo "$COUNTDOWN_SECONDS..."
  sleep 1
  COUNTDOWN_SECONDS=$((COUNTDOWN_SECONDS - 1))
done

osascript <<APPLESCRIPT
tell application "System Events"
  keystroke "$STATIC_CODE"
  if $PRESS_RETURN is 1 then key code 36
end tell
APPLESCRIPT

echo
echo "Typed code."
echo
read -k 1 "?Press any key to close..."
