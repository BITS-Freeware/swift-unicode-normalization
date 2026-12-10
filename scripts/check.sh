#!/usr/bin/env bash
# Runs exactly what CI runs. Exits non-zero on any failure.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -z "${DEVELOPER_DIR:-}" ] && [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
  export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

echo "== regenerate tables =="
python3 scripts/generate-tables.py
# Every generated file must match what the generator writes now.
if [ -n "$(git status --porcelain -- Sources/UnicodeNormalization/)" ]; then
  git status --short -- Sources/UnicodeNormalization/
  echo "error: generated tables differ from scripts/generate-tables.py output" >&2
  exit 1
fi

echo "== build =="
swift build

echo "== test =="
swift test
