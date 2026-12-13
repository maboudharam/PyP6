#!/usr/bin/env bash
# Local AppImage build: ./packaging/appimage/build.sh -> out/Pad6-v*-x86_64.AppImage
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
cd "$ROOT"

# Same naming as the release workflow: highest tag, plus -N-gSHA after it.
tag=$(git -c versionsort.suffix=- tag --merged HEAD --list 'v[0-9]*' --sort=-v:refname | head -n 1)
if [[ -n "$tag" ]]; then
  VERSION="${tag#v}"
  n=$(git rev-list --count "$tag"..HEAD)
  [[ "$n" -gt 0 ]] && VERSION="$VERSION-$n-g$(git rev-parse --short HEAD)"
else
  VERSION="0.0.0-dev-$(git rev-parse --short HEAD)"
fi
VERSION="${VERSION_OVERRIDE:-$VERSION}"

docker build -t pyp6-appimage packaging/appimage
docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e VERSION="$VERSION" \
  -v "$ROOT:/src" pyp6-appimage bash /src/packaging/appimage/build-in-container.sh
