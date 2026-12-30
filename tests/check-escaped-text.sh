#!/usr/bin/env bash
# Render the fixture and check that escaped text next to a colour stays text,
# and that spaces inside a colour function do not stop the render.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/

fail=0
# Arguments: format, content of the output, text that the content must hold.
check() {
  if ! grep -qF -- "$3" <<<"$2"; then
    echo "FAIL: the $1 output has no '$3'." >&2
    fail=1
  fi
}

for format in html latex typst docx pptx; do
  quarto render _escape-fixture.qmd --to "${format}" -M keep-typ:true >/dev/null
done

html="$(<_escape-fixture.html)"
check html "${html}" '&lt;b&gt;bold&lt;/b&gt;#ff0000'
check html "${html}" 'data-colour="rgb( 1, 2, 3)"'
if grep -qF '<b>bold' <<<"${html}"; then
  echo "FAIL: the html output turned escaped text into markup." >&2
  fail=1
fi
check latex "$(<_escape-fixture.tex)" '\textless{}b\textgreater{}bold'
check typst "$(<_escape-fixture.typ)" '\<b>bold\<\/b>\#ff0000'
check docx "$(unzip -p _escape-fixture.docx word/document.xml)" '&lt;b&gt;bold&lt;/b&gt;#ff0000'
check pptx "$(unzip -p _escape-fixture.pptx 'ppt/slides/slide*.xml')" '&lt;b&gt;bold&lt;/b&gt;#ff0000'

if [ "${fail}" -eq 0 ]; then
  echo "OK: escaped text stays text."
fi
exit "${fail}"
