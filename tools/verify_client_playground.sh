#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

./tools/check_client_playground_boundaries.sh

(
  cd client/shared_ui
  flutter test
)

(
  cd client/playground_app
  flutter test
)

(
  cd client
  flutter test test/widget_test.dart
)

echo "client 游乐场相关验证通过"
