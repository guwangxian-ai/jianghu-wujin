#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
RUNTIME="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
APP="$ROOT/江湖无禁-J.app"
MAC="$APP/Contents/MacOS"
RES="$APP/Contents/Resources"
BUILD="$ROOT/打包"
mkdir -p "$MAC" "$RES" "$ROOT/验收/J版/日志"
"$RUNTIME" --headless --path "$ROOT/游戏" --log-file "$ROOT/验收/J版/日志/打包.log" --script "$BUILD/prepare.gd" --quit-after 60
if [[ ! -f "$RES/Jianghu.icns" || "$BUILD/mark.svg" -nt "$RES/Jianghu.icns" ]]; then
/usr/bin/iconutil --convert icns -o "$RES/Jianghu.icns" "$BUILD/Jianghu.iconset"
fi
/bin/cp "$BUILD/Info.plist" "$APP/Contents/Info.plist"
/bin/cp "$BUILD/Engine-notices.txt" "$RES/Engine-notices.txt"
/bin/cp "$RUNTIME" "$MAC/GameRuntime"
/usr/bin/clang -O2 -Wall -Wextra -arch arm64 -mmacosx-version-min=13.0 -o "$MAC/Jianghu" "$BUILD/main.c"
(
  cd "$ROOT/游戏"
  LIB="$RES/Linchuan-$$.zip"
  /usr/bin/zip -q "$LIB" project.godot main.tscn main.gd core/*.gd world/*.gd ui/*.gd view/*.gd assets/*.png ui/previews/*.jpg tests/live_h.gd
  /usr/bin/unzip -tq "$LIB"
  /bin/mv "$LIB" "$RES/Linchuan.zip"
)
/usr/bin/codesign --force --sign - --timestamp=none "$MAC/GameRuntime"
/usr/bin/codesign --force --sign - --timestamp=none "$APP"
/usr/bin/codesign --verify --strict --deep "$APP"
/usr/bin/plutil -lint "$APP/Contents/Info.plist"
echo "应用已构建 $APP"

