#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

client_path_deps="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/pubspec.yaml || true)"
playground_path_deps="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/playground_app/pubspec.yaml || true)"
shared_ui_path_deps="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/shared_ui/pubspec.yaml || true)"

if [ "$(printf '%s\n' "$client_path_deps" | sed '/^$/d' | wc -l | tr -d ' ')" -ne 1 ]; then
  echo "client/pubspec.yaml 只能存在一个 path 依赖"
  exit 1
fi

if ! rg -n "^[[:space:]]+flash_im_shared_ui:[[:space:]]*$" client/pubspec.yaml >/dev/null; then
  echo "client/pubspec.yaml 必须声明 flash_im_shared_ui 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im_playground:[[:space:]]*$" client/pubspec.yaml >/dev/null; then
  echo "client/pubspec.yaml 不允许声明 flash_im_playground 依赖"
  exit 1
fi

if ! printf '%s\n' "$client_path_deps" | rg -q "path:[[:space:]]+\\./shared_ui$"; then
  echo "client/pubspec.yaml 中唯一允许的 path 依赖必须是 ./shared_ui"
  exit 1
fi

if [ "$(printf '%s\n' "$playground_path_deps" | sed '/^$/d' | wc -l | tr -d ' ')" -ne 1 ]; then
  echo "playground_app/pubspec.yaml 只能存在一个 path 依赖"
  exit 1
fi

if ! rg -n "^[[:space:]]+flash_im_shared_ui:[[:space:]]*$" client/playground_app/pubspec.yaml >/dev/null; then
  echo "playground_app/pubspec.yaml 必须声明 flash_im_shared_ui 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im:[[:space:]]*$" client/playground_app/pubspec.yaml >/dev/null; then
  echo "playground_app/pubspec.yaml 不允许声明正式产品依赖"
  exit 1
fi

if ! printf '%s\n' "$playground_path_deps" | rg -q "path:[[:space:]]+\\.\\./shared_ui$"; then
  echo "playground_app/pubspec.yaml 中唯一允许的 path 依赖必须是 ../shared_ui"
  exit 1
fi

if [ -n "$shared_ui_path_deps" ]; then
  echo "shared_ui/pubspec.yaml 不允许声明 path 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im:[[:space:]]*$|^[[:space:]]+flash_im_playground:[[:space:]]*$" client/shared_ui/pubspec.yaml >/dev/null; then
  echo "shared_ui/pubspec.yaml 不允许声明正式产品或游乐场依赖"
  exit 1
fi

if rg -n "package:flash_im_playground/" client/lib client/test >/dev/null; then
  echo "正式产品代码不允许依赖 playground_app"
  exit 1
fi

if rg -n "\\.\\./playground_app/|\\.\\./\\.\\./playground_app/|\\.\\./shared_ui/|\\.\\./\\.\\./shared_ui/" client/lib client/test >/dev/null; then
  echo "正式产品代码不允许通过相对路径依赖 playground_app 或 shared_ui 源码目录"
  exit 1
fi

if rg -n "package:flash_im/|package:flash_im_playground/" client/shared_ui/lib client/shared_ui/test >/dev/null; then
  echo "shared_ui 不允许依赖正式产品或游乐场包"
  exit 1
fi

if rg -n "\\.\\./\\.\\./lib/|\\.\\./\\.\\./playground_app/" client/shared_ui/lib client/shared_ui/test >/dev/null; then
  echo "shared_ui 不允许通过相对路径跨目录依赖正式产品或游乐场"
  exit 1
fi

if rg -n "package:flash_im/" client/playground_app/lib client/playground_app/test >/dev/null; then
  echo "playground_app 不允许直接依赖正式产品包"
  exit 1
fi

if rg -n "\\.\\./\\.\\./lib/|\\.\\./shared_ui/|\\.\\./\\.\\./shared_ui/" client/playground_app/lib client/playground_app/test >/dev/null; then
  echo "playground_app 不允许通过相对路径跨目录依赖正式产品或 shared_ui 源码目录"
  exit 1
fi

echo "边界检查通过"
