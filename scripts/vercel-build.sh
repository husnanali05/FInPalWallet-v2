#!/usr/bin/env bash
set -euo pipefail

export FLUTTER_SUPPRESS_ANALYTICS=true

# Build Flutter Web on Vercel (installs Flutter stable shallowly if not cached)
if ! command -v flutter >/dev/null 2>&1; then
  FLUTTER_CACHE_DIR="${HOME}/.flutter-sdk"
  if [ ! -x "${FLUTTER_CACHE_DIR}/bin/flutter" ]; then
    echo "[vercel-build] Installing Flutter stable SDK..."
    git clone --depth 1 -b stable https://github.com/flutter/flutter.git "${FLUTTER_CACHE_DIR}"
  fi
  git config --global --add safe.directory "${FLUTTER_CACHE_DIR}" || true
  export PATH="${FLUTTER_CACHE_DIR}/bin:${PATH}"
fi

flutter config --no-analytics --enable-web
flutter --version
flutter pub get
flutter build web --release --no-tree-shake-icons
