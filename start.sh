#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLUTTER_DIR="$ROOT_DIR/Monassebty-flutter"
BACKEND_DIR="$ROOT_DIR/backend"
SKIP_BUILD=0

for arg in "$@"; do
  case "$arg" in
    --skip-build)
      SKIP_BUILD=1
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./start.sh [--skip-build]

Builds the Flutter web app and starts the backend API + LAN preview host
on both http://127.0.0.1:8765 and your Wi-Fi IP address.

Options:
  --skip-build   Skip `flutter build web` if build/web/index.html already exists.
  -h, --help     Show this help message.
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Run ./start.sh --help for usage." >&2
      exit 1
      ;;
  esac
done

for cmd in flutter node npm; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
done

if [ ! -f "$FLUTTER_DIR/.dart_tool/package_config.json" ]; then
  echo "Installing Flutter dependencies..."
  (cd "$FLUTTER_DIR" && flutter pub get)
fi

if [ "$SKIP_BUILD" -eq 0 ] || [ ! -f "$FLUTTER_DIR/build/web/index.html" ]; then
  echo "Building Flutter web app..."
  (cd "$FLUTTER_DIR" && flutter build web --no-web-resources-cdn)
else
  echo "Skipping Flutter web build (using existing Monassebty-flutter/build/web)."
fi

if [ ! -d "$BACKEND_DIR/node_modules" ]; then
  echo "Installing backend dependencies..."
  (cd "$BACKEND_DIR" && npm ci)
fi

check_port() {
  local port="$1"
  if command -v ss >/dev/null 2>&1 && ss -ltn "( sport = :$port )" 2>/dev/null | grep -q ":$port"; then
    echo "Port $port is already in use. Stop the existing server first:" >&2
    ss -ltnp "( sport = :$port )" 2>/dev/null >&2 || true
    return 1
  fi
}

for p in "${PORT:-8080}" "${CATALOG_PORT:-8081}" "${PLANNER_PORT:-8082}" "${QUOTES_PORT:-8083}" "${PREVIEW_PORT:-8765}"; do
  check_port "$p"
done

echo "Starting Monasebty backend and LAN preview host..."
cd "$BACKEND_DIR"
exec npm run demo:lan
