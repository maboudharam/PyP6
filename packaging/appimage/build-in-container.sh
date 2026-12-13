#!/usr/bin/env bash
# Runs inside the AlmaLinux 8 image (see Dockerfile). Writes the AppImage
# to /src/out. VERSION comes from build.sh.
set -euo pipefail
: "${VERSION:?VERSION must be set}"

PKG=/src/packaging/appimage
WORK=$(mktemp -d)
cd "$WORK"

# Stamped copy: the script in git keeps APP_VERSION = None.
sed "s/^APP_VERSION = .*/APP_VERSION = \"$VERSION\"/" /src/Pad6.py > Pad6.py
grep -qx "APP_VERSION = \"$VERSION\"" Pad6.py

# ffmpeg/ffprobe, shared build (targets glibc 2.28 like this image).
mkdir -p ffdl ffbin
curl -fsSL -o ffdl/ff.tar.xz \
  https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-linux64-gpl-shared.tar.xz
tar -xJf ffdl/ff.tar.xz -C ffdl
cp ffdl/*/bin/ffmpeg ffdl/*/bin/ffprobe ffbin/
for lib in ffdl/*/lib/*.so.*; do
  [[ "$lib" =~ \.so\.[0-9]+$ ]] && cp -L "$lib" ffbin/
done

python3.12 -m PyInstaller --name Pad6 -y --clean --windowed --onedir \
  --collect-data tkinterdnd2 --runtime-hook "$PKG/rth_portaudio.py" \
  --add-binary "ffbin/ffmpeg:." --add-binary "ffbin/ffprobe:." \
  --add-binary "ffbin/*.so.*:." \
  --add-binary "/usr/local/lib/libportaudio.so.2:." \
  Pad6.py

# System libs that must come from the host (ALSA plugins, fontconfig,
# X11, GL...): the AppImage project's official exclude list.
curl -fsSL -o excludelist \
  https://raw.githubusercontent.com/AppImageCommunity/pkg2appimage/master/excludelist
grep -oE '^[^# ]+' excludelist | while read -r lib; do
  rm -fv "dist/Pad6/_internal/$lib"
done

# AppDir layout: the onedir bundle under usr/lib/pad6.
APPDIR=Pad6.AppDir
mkdir -p "$APPDIR/usr/lib" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/256x256/apps"
cp -a dist/Pad6 "$APPDIR/usr/lib/pad6"
cp "$PKG/AppRun" "$APPDIR/AppRun"
cp "$PKG/pad6.desktop" "$APPDIR/pad6.desktop"
cp "$PKG/pad6.desktop" "$APPDIR/usr/share/applications/"
python3.12 - "$APPDIR" <<'PY'
import sys
from PIL import Image
ico = Image.open("/src/pad6logo.ico")
size = max(ico.info.get("sizes", [ico.size]))
ico.size = size
img = ico.convert("RGBA").resize((256, 256))
img.save(f"{sys.argv[1]}/pad6.png")
img.save(f"{sys.argv[1]}/usr/share/icons/hicolor/256x256/apps/pad6.png")
PY

mkdir -p /src/out
name="Pad6-v$VERSION-x86_64.AppImage"
ARCH=x86_64 /opt/appimagetool/AppRun \
  -u "gh-releases-zsync|maboudharam|PyP6|latest|Pad6-*-x86_64.AppImage.zsync" \
  "$APPDIR" "/src/out/$name"
mv -f ./*.zsync /src/out/ 2>/dev/null || true
ls -la /src/out
