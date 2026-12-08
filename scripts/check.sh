#!/usr/bin/env bash
# Runs exactly what CI runs. Exits non-zero on any failure.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -z "${DEVELOPER_DIR:-}" ] && [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
  export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

echo "== regenerate tables =="
python3 scripts/generate-tables.py
git diff --exit-code Sources/UnicodeNormalization/GeneratedTables.swift

echo "== build =="
swift build

echo "== test =="
swift test
