#!/bin/sh
set -eu

if [ "$#" -gt 1 ]; then
  printf 'Usage: %s [output.pdf]\n' "$0" >&2
  exit 2
fi

repo_dir=$(CDPATH='' cd "$(dirname "$0")" && pwd)
output=${1:-nourishing-recipes.pdf}
case "$output" in
  /*) ;;
  *) output="$PWD/$output" ;;
esac
if [ -d "$output" ]; then
  printf 'Expected a PDF filename, got a directory: %s\n' "$output" >&2
  exit 2
fi

if ! command -v pandoc >/dev/null 2>&1; then
  printf 'Pandoc is required. Install it from https://pandoc.org/installing.html.\n' >&2
  exit 1
fi

chrome=${CHROME_BIN:-}
if [ -z "$chrome" ]; then
  if [ -x '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' ]; then
    chrome='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  else
    chrome=$(command -v google-chrome || command -v chromium || true)
  fi
fi
if [ -z "$chrome" ] || ! command -v "$chrome" >/dev/null 2>&1; then
  printf 'Google Chrome or Chromium is required. Set CHROME_BIN if it is installed in a custom location.\n' >&2
  exit 1
fi

build_dir=$(mktemp -d /tmp/nourishing-recipes.XXXXXX)
chrome_pid=
cleanup() {
  if [ -n "$chrome_pid" ]; then
    kill -KILL "$chrome_pid" 2>/dev/null || true
    wait "$chrome_pid" 2>/dev/null || true
  fi
  rm -rf "$build_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cat > "$build_dir/print.css" <<'CSS'
@page { size: letter; margin: 0.65in 0.75in; }
:root {
  --ink: #203638;
  --teal-dark: #103f43;
  --teal: #225f63;
  --aquamarine: #78cdb9;
  --wash: #e5f6f1;
  --rule: #a4c9c3;
}
body {
  max-width: 7in;
  margin: 2rem auto;
  padding: 0 1rem;
  color: var(--ink);
  font: 11pt/1.38 system-ui, sans-serif;
  print-color-adjust: exact;
}
h1, h3 {
  font-family: Georgia, serif;
  color: var(--teal-dark);
  line-height: 1.08;
}
h1 {
  margin: 0 0 0.62em;
  padding: 0.9em 0.65em 0.75em;
  border-top: 0.14in solid var(--teal);
  border-bottom: 2pt solid var(--aquamarine);
  background: var(--wash);
  font-size: 47pt;
  letter-spacing: -0.025em;
}
h2, h4 {
  color: var(--teal);
  font-size: 10pt;
  font-weight: 700;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}
h2 { margin: 0 0 0.65em; }
h3 { margin: 0 0 0.32em; font-size: 30pt; letter-spacing: -0.015em; }
h4 { margin: 0.8em 0 0.48em; padding-bottom: 0.32em; border-bottom: 1pt solid var(--rule); }
section.level4[id^="stage-"] > h4 { font-size: 13pt; }
h5 { margin: 0.3em 0 0.16em; color: var(--teal-dark); font-size: 10.5pt; }
p { margin: 0 0 0.58em; }
ul, ol { margin: 0 0 0.45em; padding-inline-start: 1.4em; }
li { margin: 0 0 0.16em; }
li::marker { color: var(--teal); }
a { color: var(--teal-dark); text-underline-offset: 0.18em; }
#table-of-contents > ul { list-style: none; padding: 0; }
#table-of-contents > ul > li {
  border-top: 1pt solid var(--rule);
  padding: 0.65em 0.15em;
}
#table-of-contents > ul > li > a { font-weight: 700; }
#table-of-contents ul ul { margin: 0.35em 0 0; }
section.level3 > p:has(> strong:first-child) {
  margin: 0.75em 0;
  padding: 0.55em 0.75em;
  border-inline-start: 3pt solid var(--teal);
  background: var(--wash);
}
section[id="instructions"] li, section[id^="instructions-"] li { margin-bottom: 0.35em; }
@media (min-width: 6in) {
  section:is(.level3, .level4):has(> section:is([id="ingredients"], [id^="ingredients-"]) +
                       section:is([id="instructions"], [id^="instructions-"])) {
    display: grid;
    grid-template-columns: minmax(0, 2fr) minmax(0, 3fr);
    column-gap: 0.32in;
    align-items: start;
  }
  section:is(.level3, .level4) > * { grid-column: 1 / -1; }
  section:is(.level3, .level4) > section:is([id="ingredients"], [id^="ingredients-"]) +
    section:is([id="instructions"], [id^="instructions-"]) { grid-column: 2; }
  section:is(.level3, .level4) > section:is([id="ingredients"], [id^="ingredients-"]):has(+
    section:is([id="instructions"], [id^="instructions-"])) { grid-column: 1; }
}
@media print {
  body { max-width: none; margin: 0; padding: 0; }
  section.level2 + section.level2,
  section.level3 + section.level3,
  section.level4[id^="stage-"] + section.level4[id^="stage-"] { break-before: page; }
  h1, h2, h3, h4, h5 { break-after: avoid; }
  li { break-inside: avoid; }
}
CSS

pandoc "$repo_dir/recipes.md" --from=gfm+gfm_auto_identifiers --to=html5 \
  --standalone --section-divs --metadata pagetitle='Nourishing Recipes' \
  --css=print.css --output="$build_dir/recipes.html"

"$chrome" --headless --disable-background-networking --no-pdf-header-footer \
  --user-data-dir="$build_dir/chrome" \
  --print-to-pdf="$build_dir/recipes.pdf" "file://$build_dir/recipes.html" \
  > "$build_dir/chrome.log" 2>&1 &
chrome_pid=$!

# Chrome can keep running after printing. Wait for the PDF end marker so we
# can save a complete file even if this isolated browser does not exit.
rendered_pdf="$build_dir/recipes.pdf"
seconds=0
while [ "$seconds" -lt 60 ]; do
  if [ -s "$rendered_pdf" ] && tail -n 1 "$rendered_pdf" | grep -qx '%%EOF'; then
    cp "$rendered_pdf" "$output"
    printf '%s\n' "$output"
    exit 0
  fi
  if ! kill -0 "$chrome_pid" 2>/dev/null; then
    wait "$chrome_pid" || true
    chrome_pid=
    break
  fi
  sleep 1
  seconds=$((seconds + 1))
done

printf 'Chrome could not produce a complete recipe PDF.\n' >&2
cat "$build_dir/chrome.log" >&2
exit 1
