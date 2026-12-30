#!/bin/zsh
set -e
cd "$(dirname "$0")"
exec "/Applications/Godot.app/Contents/MacOS/Godot" --path "$PWD/游戏" "$@"

