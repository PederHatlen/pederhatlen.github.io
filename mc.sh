#!/bin/bash

MC_PORT="25565"

set -e

# Accept the address either as a plain positional argument ("tc...")
# or as --addr=tc... / --addr tc...
TC_ADDR=""
prev=""
for arg in "$@"; do
  if [ "$prev" = "--addr" ]; then TC_ADDR="$arg"; prev=""; continue; fi
  case "$arg" in
    tc*)      TC_ADDR="$arg" ;;
    *)        prev="$arg" ;;
  esac
done

# Sanity check so friends get a clear error instead of a cryptic one
if [ -z "$TC_ADDR" ] || [[ "$TC_ADDR" == tcXXXX* ]]; then
  echo "❌ No tailcat address configured!"
  echo "   Run me like:  bash $0 YOUR_ADDRESS_HERE"
  exit 1
fi

# Make sure Homebrew is on PATH (Apple Silicon vs Intel)
if [ -d /opt/homebrew/bin ]; then
  export PATH="/opt/homebrew/bin:$PATH"
else
  export PATH="/usr/local/bin:$PATH"
fi

# Install tailcat if it's missing (via Homebrew, one-time)
if ! command -v tailcat >/dev/null 2>&1; then
  echo "Tailcat isn't installed yet, installing (one-time, may ask for your password)..."
  if ! command -v brew >/dev/null 2>&1; then
    echo "Installing Homebrew first (this needs your Mac login password)..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
  fi
  brew install tailcat
  echo "tailcat installed! 🎉"
fi

# Check if Minecraft is already using the port (server still running?)
if lsof -nP -iTCP:"$MC_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  pkill -f "tailcat forward" 2>/dev/null || true
  sleep 1
fi

# Connect!
echo "Connecting to the Minecraft host..."
echo ""
echo "Open Minecraft → Multiplayer → Add Server"
echo "and use this address:  127.0.0.1"
echo ""
echo "────────────────────────────────────────"
echo "  KEEP THIS WINDOW OPEN WHILE YOU PLAY"
echo "────────────────────────────────────────"
echo "To quit, press Ctrl + c or Close this window"

# Keeps the tunnel alive until the window is closed or Ctrl-C.
# </dev/tty so it behaves when run through a pipe (curl | bash)
exec tailcat forward "$TC_ADDR" "$MC_PORT" < /dev/tty
