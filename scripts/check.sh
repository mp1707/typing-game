#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v luajit >/dev/null 2>&1; then
    echo "error: luajit is not installed." >&2
    exit 1
fi

if ! command -v luacheck >/dev/null 2>&1; then
    echo "error: luacheck is not installed." >&2
    exit 1
fi

LUA_FILES=()
while IFS= read -r file; do
    LUA_FILES+=("$file")
done < <(rg --files -g '*.lua' main.lua conf.lua src levels)

echo "[1/2] Syntax check (luajit parser)"
for file in "${LUA_FILES[@]}"; do
    luajit -b "$file" /dev/null >/dev/null
done

echo "[2/2] Lint check (luacheck)"
luacheck main.lua conf.lua src levels --globals love --codes --no-max-line-length --ignore 212 213

echo "All checks passed."
