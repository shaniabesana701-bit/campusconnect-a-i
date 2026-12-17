#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.41.9}"
FLUTTER_ARCHIVE="/tmp/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"

if ! command -v flutter >/dev/null 2>&1; then
  curl --fail --location --retry 3 \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    --output "$FLUTTER_ARCHIVE"
  tar -xf "$FLUTTER_ARCHIVE" -C /tmp
  export PATH="/tmp/flutter/bin:$PATH"
fi

flutter config --enable-web
flutter pub get
flutter build web --release
