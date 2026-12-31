#!/usr/bin/env bash
# Render a page whose JSON export cannot be written, and check that the page is
# written with a warning.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/
rm -f _json-fail-fixture.html
log=$(mktemp)
trap 'rm -f "${log}"' EXIT

if ! quarto render _json-fail-fixture.qmd >"${log}" 2>&1; then
  cat "${log}" >&2
  echo "FAIL: a JSON export that cannot be written stopped the render." >&2
  exit 1
fi

fail=0
if ! grep -q 'class="preview-colour"' _json-fail-fixture.html; then
  echo "FAIL: the page has no colour mark." >&2
  fail=1
fi
# Quarto writes "(W)" before a warning and "(E)" before an error.
if ! grep -q '(W).*Failed to write JSON export' "${log}"; then
  cat "${log}" >&2
  echo "FAIL: no warning for the JSON export." >&2
  fail=1
fi
if [ "${fail}" -eq 0 ]; then
  echo "OK: a failed JSON export is a warning."
fi
exit "${fail}"
