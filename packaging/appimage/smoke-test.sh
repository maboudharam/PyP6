#!/usr/bin/env bash
# Starts the AppImage in clean containers of several distros (Xvfb only)
# and checks it is still running after 20 s. Usage: smoke-test.sh <AppImage>
set -uo pipefail
APPIMAGE=$(readlink -f "${1:?usage: smoke-test.sh <AppImage>}")

# image|command installing what any desktop has: X (Xvfb here), ALSA, fontconfig
DISTROS=(
  "debian:12|apt-get update -qq && apt-get install -y -qq xvfb libasound2 fontconfig >/dev/null 2>&1"
  "ubuntu:22.04|apt-get update -qq && apt-get install -y -qq xvfb libasound2 fontconfig >/dev/null 2>&1"
  "ubuntu:24.04|apt-get update -qq && apt-get install -y -qq xvfb libasound2t64 fontconfig >/dev/null 2>&1"
  "fedora:latest|dnf -y -q install xorg-x11-server-Xvfb alsa-lib fontconfig >/dev/null 2>&1"
  "almalinux:9|dnf -y -q install xorg-x11-server-Xvfb alsa-lib fontconfig >/dev/null 2>&1"
  "archlinux:latest|pacman -Sy --noconfirm --quiet xorg-server-xvfb alsa-lib fontconfig ttf-dejavu >/dev/null 2>&1"
  "opensuse/tumbleweed:latest|zypper -q -n install xorg-x11-server-Xvfb libasound2 fontconfig dejavu-fonts >/dev/null 2>&1"
)

read -r -d '' TEST <<'SH'
set -u
cd /tmp && /app.AppImage --appimage-extract >/dev/null
eval "$INSTALL_XVFB"
missing=$(LD_LIBRARY_PATH=squashfs-root/usr/lib/pad6/_internal find squashfs-root/usr/lib/pad6 -type f \( -name '*.so*' -o -name Pad6 \) \
  -exec ldd {} \; 2>/dev/null | grep 'not found' | sort -u)
[ -n "$missing" ] && echo "LIBS MANQUANTES:" && echo "$missing"
Xvfb :99 >/dev/null 2>&1 & sleep 2
DISPLAY=:99 APPIMAGE_EXTRACT_AND_RUN=1 /app.AppImage >/tmp/run.log 2>&1 & pid=$!
sleep 20
if kill -0 $pid 2>/dev/null; then echo OK; else echo "ECHEC"; tail -20 /tmp/run.log; exit 1; fi
SH

fail=0
for entry in "${DISTROS[@]}"; do
  image=${entry%%|*}
  printf '== %-28s ' "$image"
  out=$(docker run --rm -v "$APPIMAGE:/app.AppImage:ro" -e INSTALL_XVFB="${entry#*|}" \
        "$image" bash -c "$TEST" 2>&1 | grep -v -e "^Unable to find image" -e "Pull" -e "^Digest" -e "^Status" -e "^latest" -e "^[0-9a-f]\{12\}:")
  rc=$?
  echo "$out" | tail -n 25
  [[ $rc -ne 0 ]] && fail=1
done
exit $fail
