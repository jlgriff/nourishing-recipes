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
stop_chrome() {
  if [ -n "$chrome_pid" ]; then
    kill -KILL "$chrome_pid" 2>/dev/null || true
    wait "$chrome_pid" 2>/dev/null || true
    chrome_pid=
  fi
}
cleanup() {
  stop_chrome
  rm -rf "$build_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cp "$repo_dir/artwork/pear.png" "$build_dir/pear.png"
cat > "$build_dir/print.css" <<'CSS'
@page {
  size: letter;
  margin: 0.65in 0.7in 0.72in;
  @bottom-left {
    content: "Nourishing Recipes";
    width: 50%;
    margin-top: 12pt;
    padding-top: 6pt;
    border-top: 0.6pt solid #a6bab1;
    vertical-align: top;
    color: #355950;
    font: italic 9pt Georgia, serif;
  }
  @bottom-right {
    content: counter(page);
    width: 50%;
    margin-top: 12pt;
    padding-top: 6pt;
    border-top: 0.6pt solid #a6bab1;
    vertical-align: top;
    color: #355950;
    font: 9pt Georgia, serif;
  }
}
@page :first {
  margin-top: 0.25in;
  margin-bottom: 0.45in;
}
:root {
  --ink: #202f2b;
  --forest: #174c45;
  --moss: #52634b;
  --wash: #eef5f0;
  --rule: #b8c8bb;
  --brass: #99733f;
  --display: Baskerville, "Iowan Old Style", Georgia, serif;
  --text: "STIX Two Text", Georgia, serif;
  --sans: "Helvetica Neue", Arial, sans-serif;
}
body {
  max-width: 7.1in;
  margin: 2rem auto;
  padding: 0 1rem;
  color: var(--ink);
  font: 12pt/1.38 var(--text);
  print-color-adjust: exact;
}
h1, h2, h3, h4, h5, p, ul, ol { margin: 0; }
h1, h3, h4, h5 { color: var(--forest); }
h1 {
  box-sizing: border-box;
  min-height: 0.82in;
  display: flex;
  align-items: center;
  padding: 0.1in 40% 0.12in 0.34in;
  border-block: 1pt solid var(--forest);
  background: #f3f4e9 url(pear.png) no-repeat right 0.28in center / auto 86%;
  font: 40pt/0.93 var(--display);
  letter-spacing: -0.045em;
}
h2 {
  margin-bottom: 9pt;
  color: var(--moss);
  font: 700 9pt/1.2 var(--sans);
  text-transform: uppercase;
  letter-spacing: 0.14em;
}
h3 {
  margin-bottom: 9pt;
  font: 36pt/1.02 var(--display);
  letter-spacing: -0.035em;
  text-wrap: balance;
}
.level3 > p {
  margin-bottom: 12pt;
  font: italic 14pt/1.28 var(--display);
}
.level3 > p:has(> strong:first-child) {
  padding-block: 8pt;
  margin: 2pt 0 15pt;
  border-block: 0.6pt solid var(--rule);
  font: 10pt/1.45 var(--sans);
}
.level3 > p > strong { color: var(--forest); }
#cheddar-drop-biscuits-with-einkorn > h3 { margin-bottom: 4pt; }
#cheddar-drop-biscuits-with-einkorn > p { margin-bottom: 5pt; }
#cheddar-drop-biscuits-with-einkorn > p:has(> strong:first-child) {
  padding: 0;
  border: 0;
  margin: 0 0 4pt;
  font: 10pt/1.3 var(--sans);
}
#cheddar-drop-biscuits-with-einkorn > p:last-of-type { margin-bottom: 12pt; }
#cottage-cheese-from-raw-milk > p:has(> strong:first-child) {
  padding-block: 5pt;
  margin-bottom: 8pt;
}
#white-bread-with-einkorn-sliceable > h3 { margin-bottom: 4pt; }
#white-bread-with-einkorn-sliceable > p {
  margin-bottom: 6pt;
  font: italic 11.5pt/1.2 var(--display);
}
#white-bread-with-einkorn-sliceable > section:is([id="instructions"], [id^="instructions-"]) {
  font: 11.3pt/1.32 var(--text);
}
#white-bread-with-einkorn-sliceable section:is([id="instructions"], [id^="instructions-"]) ol > li {
  margin-bottom: 2pt;
}
#beef-bone-broth-stove-or-slow-cooker > h3 { font-size: 32pt; }
#beef-bone-broth-stove-or-slow-cooker > p:not(:has(> strong:first-child)) {
  margin-bottom: 8pt;
  font: italic 12pt/1.25 var(--display);
}
#beef-bone-broth-stove-or-slow-cooker > p:has(> strong:first-child) {
  padding-block: 5pt;
  margin-bottom: 8pt;
  font: 9.5pt/1.35 var(--sans);
}
#beef-bone-broth-stove-or-slow-cooker > section:is([id="ingredients"], [id^="ingredients-"]) {
  padding-block: 8pt;
  font: 10.8pt/1.3 var(--text);
}
#beef-bone-broth-stove-or-slow-cooker > section:is([id="instructions"], [id^="instructions-"]) {
  padding-top: 7pt;
  font: 11pt/1.27 var(--text);
}
#beef-bone-broth-stove-or-slow-cooker section.level5 > h5 {
  margin: 4pt 0 2pt;
  font: 700 10.7pt/1.25 var(--text);
}
#beef-bone-broth-stove-or-slow-cooker section.level5 ol > li { margin-bottom: 3pt; }
section[id^="stage-"] > h4 {
  margin: 2pt 0 10pt;
  font: 23pt/1.1 var(--display);
}
section[id^="stage-"] > p {
  margin: 0 0 12pt;
  padding-left: 9pt;
  border-left: 2pt solid var(--brass);
  font: 11pt/1.35 var(--text);
}
ul, ol { padding-inline-start: 1.15em; }
li { margin-bottom: 3pt; }
li::marker { color: var(--forest); }
a { color: inherit; }
#table-of-contents { margin-top: 0.05in; }
#table-of-contents > h2 {
  margin-bottom: 4pt;
  font: italic 23pt/1.2 var(--display);
  color: var(--forest);
  letter-spacing: normal;
  text-transform: none;
}
#table-of-contents ul { list-style: none; padding: 0; }
#table-of-contents > ul {
  columns: 2;
  column-gap: 0.38in;
  column-fill: balance;
}
#table-of-contents > ul > li {
  display: block;
  break-inside: avoid-column;
  padding-top: 3pt;
  margin: 0 0 6pt;
  border-top: 0.6pt solid var(--rule);
}
#table-of-contents a { text-decoration: none; }
#table-of-contents a:hover { text-decoration: underline; }
#table-of-contents > ul > li > a {
  display: block;
  margin-bottom: 3pt;
  font: 700 9pt/1.4 var(--sans);
  color: var(--moss);
  letter-spacing: 0.09em;
  text-transform: uppercase;
}
#table-of-contents ul ul li { margin: 0 0 2pt; font: 12pt/1.3 var(--display); }
#table-of-contents ul ul a {
  display: block;
  position: relative;
  padding-right: 1.8em;
}
#table-of-contents ul ul a::after {
  position: absolute;
  right: 0;
  font-variant-numeric: lining-nums tabular-nums;
  color: var(--forest);
}
#table-of-contents ul ul li:last-child { margin-bottom: 0; }
#table-of-contents > p {
  margin: 5pt 0 3pt;
  color: var(--forest);
  font: 700 9pt/1.2 var(--sans);
  letter-spacing: 0.04em;
}
#table-of-contents > table {
  width: 100%;
  border-collapse: collapse;
  table-layout: fixed;
}
#table-of-contents > table th,
#table-of-contents > table td {
  padding: 1pt 0;
  border-top: 0.5pt solid var(--rule);
  text-align: left;
  font: 9.5pt/1.2 var(--sans);
}
#table-of-contents > table th { color: var(--forest); font-weight: 700; }
#table-of-contents > table th + th,
#table-of-contents > table td + td { padding-left: 12pt; }

section:is([id="ingredients"], [id^="ingredients-"]) {
  padding: 10pt 12pt 12pt;
  border-top: 1.4pt solid var(--forest);
  background: var(--wash);
  font: 11.3pt/1.37 var(--text);
}
section:is([id="instructions"], [id^="instructions-"]) {
  padding-top: 10pt;
  border-top: 1.4pt solid var(--forest);
}
section:is([id="ingredients"], [id^="ingredients-"], [id="instructions"], [id^="instructions-"]) > :is(h4, h5) {
  font: italic 18pt/1.05 var(--display);
  margin: 0 0 9pt;
}
section:is([id="ingredients"], [id^="ingredients-"]) > .level5 > h5 { font: 700 10.7pt/1.25 var(--text); margin: 0 0 3pt; }
section:is([id="ingredients"], [id^="ingredients-"]) > .level5 + .level5 { margin-top: 8pt; }
#cinnamon-rolls-with-einkorn > section:is([id="ingredients"], [id^="ingredients-"]) > .level5 {
  break-inside: avoid;
}
#cinnamon-rolls-with-einkorn > section:is([id="ingredients"], [id^="ingredients-"]) {
  padding-block: 8pt;
}
#cinnamon-rolls-with-einkorn > section:is([id="ingredients"], [id^="ingredients-"]) > .level5 + .level5 {
  margin-top: 5pt;
}
#cinnamon-rolls-with-einkorn > section:is([id="ingredients"], [id^="ingredients-"]) li {
  margin-bottom: 1.5pt;
}
#cinnamon-rolls-with-einkorn section:is([id="instructions"], [id^="instructions-"]) {
  font: 11.3pt/1.32 var(--text);
}
section:is([id="ingredients"], [id^="ingredients-"]) ul { padding-inline-start: 10pt; }
section:is([id="ingredients"], [id^="ingredients-"]) li::marker { font-size: 0.78em; }
section.level4:has(> table) {
  padding: 0;
  border: 0;
  background: none;
}
section.level4:has(> table) > h4 { margin-bottom: 4pt; }
section.level4 > table {
  width: 84%;
  margin-inline: 0;
  border-collapse: collapse;
  table-layout: fixed;
}
section.level4 > table th:nth-child(2),
section.level4 > table td:nth-child(2) { width: 44%; }
section.level4 > table th,
section.level4 > table td {
  padding: 1.5pt 7pt;
  border-bottom: 0.5pt solid var(--rule);
  vertical-align: top;
}
section.level4 > table th {
  background: var(--wash);
  color: var(--forest);
  font: 700 9pt/1.2 var(--sans);
  text-align: left;
}
section.level4 > table td { font: 10pt/1.22 var(--text); }
section.level4 > table tr { break-inside: avoid; }
section.level3:has(> section.level4 > table) > section.level4:has(> ol) {
  margin-top: 8pt;
  padding-top: 6pt;
}
section.level3:has(> section.level4 > table) > section.level4:has(> ol) li { margin-bottom: 3pt; }
#cheddar-drop-biscuits-with-einkorn > section.level4:has(> ol) ol {
  font: 11pt/1.25 var(--text);
}
ol { padding-inline-start: 1.55em; }
ol > li { margin-bottom: 6pt; padding-left: 2pt; }
ol > li::marker { font: 700 10pt var(--sans); }
li:last-child { margin-bottom: 0; }
#cottage-cheese-from-raw-milk > section:is([id="instructions"], [id^="instructions-"]) {
  padding-top: 7pt;
  font: 11.2pt/1.3 var(--text);
}
#cottage-cheese-from-raw-milk > section:is([id="instructions"], [id^="instructions-"]) > h4 {
  margin-bottom: 6pt;
}
#cottage-cheese-from-raw-milk > section:is([id="instructions"], [id^="instructions-"]) ol > li {
  margin-bottom: 3pt;
}
#granola-in-a-crock-pot > section:is([id="ingredients"], [id^="ingredients-"]) {
  padding-block: 8pt;
  font: 10.7pt/1.25 var(--text);
}
#granola-in-a-crock-pot > section:is([id="ingredients"], [id^="ingredients-"]) > .level5 + .level5 {
  margin-top: 5pt;
}
#granola-in-a-crock-pot > section:is([id="ingredients"], [id^="ingredients-"]) li {
  margin-bottom: 1pt;
}
#granola-in-a-crock-pot > section:is([id="instructions"], [id^="instructions-"]) {
  padding-top: 7pt;
  font: 11.2pt/1.3 var(--text);
}
#granola-in-a-crock-pot > section:is([id="instructions"], [id^="instructions-"]) > h4 {
  margin-bottom: 6pt;
}
#granola-in-a-crock-pot > section:is([id="instructions"], [id^="instructions-"]) ol > li {
  margin-bottom: 3pt;
}
#beef-pot-roast-with-root-vegetables-slow-cooker > section:is([id="ingredients"], [id^="ingredients-"]) {
  padding-block: 8pt;
  font: 10.7pt/1.25 var(--text);
}
#beef-pot-roast-with-root-vegetables-slow-cooker > section:is([id="ingredients"], [id^="ingredients-"]) > .level5 {
  margin-top: 5pt;
}
#beef-pot-roast-with-root-vegetables-slow-cooker > section:is([id="ingredients"], [id^="ingredients-"]) li {
  margin-bottom: 1.5pt;
}
:is(#beef-and-pork-stew-farmhouse-style, #lentil-stew-with-beef-or-pork-slow-cooker, #white-bean-soup-with-pork-or-beef-slow-cooker) > section:is([id="ingredients"], [id^="ingredients-"]) {
  padding-block: 8pt;
  break-inside: avoid;
  font: 10.7pt/1.25 var(--text);
}
:is(#beef-and-pork-stew-farmhouse-style, #lentil-stew-with-beef-or-pork-slow-cooker, #white-bean-soup-with-pork-or-beef-slow-cooker) > section:is([id="ingredients"], [id^="ingredients-"]) > .level5 + .level5 {
  margin-top: 5pt;
}
:is(#beef-and-pork-stew-farmhouse-style, #lentil-stew-with-beef-or-pork-slow-cooker, #white-bean-soup-with-pork-or-beef-slow-cooker) > section:is([id="ingredients"], [id^="ingredients-"]) li {
  margin-bottom: 1.5pt;
}
#cinnamon-rolls-with-einkorn > section.level4[id^="stage-"] > h4 { margin-bottom: 6pt; }
#cinnamon-rolls-with-einkorn section:is([id="instructions"], [id^="instructions-"]) { padding-top: 6pt; }
#cinnamon-rolls-with-einkorn section:is([id="instructions"], [id^="instructions-"]) > h5 { margin-bottom: 6pt; }
#cinnamon-rolls-with-einkorn section:is([id="instructions"], [id^="instructions-"]) ol > li { margin-bottom: 3pt; }
#cinnamon-rolls-with-einkorn section:is([id="instructions"], [id^="instructions-"]) ol > li:last-child { margin-bottom: 0; }
@media (min-width: 6in) {
  section:is(.level3, .level4):has(> section:is([id="ingredients"], [id^="ingredients-"]) +
                       section:is([id="instructions"], [id^="instructions-"])) {
    display: grid;
    grid-template-columns: minmax(0, 2fr) minmax(0, 3fr);
    column-gap: 0.32in;
    align-items: start;
  }
  section.level3:has(> section:is([id="instructions"], [id^="instructions-"]) > ol > li:only-child) {
    grid-template-columns: minmax(0, 1.1fr) minmax(0, 1fr);
  }
  #beef-pot-roast-with-root-vegetables-slow-cooker {
    grid-template-columns: minmax(0, 0.95fr) minmax(0, 1.05fr);
  }
  section:is(.level3, .level4) > * { grid-column: 1 / -1; }
  section:is(.level3, .level4) > section:is([id="ingredients"], [id^="ingredients-"]) +
    section:is([id="instructions"], [id^="instructions-"]) { grid-column: 2; }
  section:is(.level3, .level4) > section:is([id="ingredients"], [id^="ingredients-"]):has(+
    section:is([id="instructions"], [id^="instructions-"])) { grid-column: 1; }
  #fruit-muffins-with-maple-and-cinnamon,
  #cheddar-drop-biscuits-with-einkorn,
  #granola-in-a-crock-pot,
  #beef-and-pork-stew-farmhouse-style,
  #lentil-stew-with-beef-or-pork-slow-cooker,
  #white-bean-soup-with-pork-or-beef-slow-cooker,
  #cottage-cheese-from-raw-milk { display: block; }
}
@media print {
  body { max-width: none; margin: 0; padding: 0; }
  section.level2 + section.level2,
  section.level3 + section.level3,
  section.level4[id^="stage-"] + section.level4[id^="stage-"] { break-before: page; }
  #cinnamon-rolls-with-einkorn > section.level4[id^="stage-"] + section.level4[id^="stage-"] {
    break-before: auto;
  }
  :is(#beef-and-pork-stew-farmhouse-style, #lentil-stew-with-beef-or-pork-slow-cooker, #white-bean-soup-with-pork-or-beef-slow-cooker) > section:is([id="instructions"], [id^="instructions-"]) {
    break-before: page;
  }
  h1, h2, h3, h4, h5 { break-after: avoid; }
  li { break-inside: avoid; }
}
CSS

pandoc "$repo_dir/recipes.md" --from=gfm+gfm_auto_identifiers --to=html5 \
  --standalone --section-divs --metadata pagetitle='Nourishing Recipes' \
  --css=print.css --output="$build_dir/recipes.html"

render_pdf() {
  rendered_pdf="$build_dir/$1.pdf"
  "$chrome" --headless --disable-background-networking --no-pdf-header-footer \
    --user-data-dir="$build_dir/profile-$1" \
    --print-to-pdf="$rendered_pdf" "file://$build_dir/recipes.html" \
    > "$build_dir/chrome.log" 2>&1 &
  chrome_pid=$!

  # Chrome can keep running after printing. Wait for a complete file.
  seconds=0
  while [ "$seconds" -lt 60 ]; do
    if [ -s "$rendered_pdf" ] && tail -n 1 "$rendered_pdf" | grep -qx '%%EOF'; then
      stop_chrome
      return 0
    fi
    if ! kill -0 "$chrome_pid" 2>/dev/null; then
      break
    fi
    sleep 1
    seconds=$((seconds + 1))
  done
  printf 'Chrome could not produce a complete recipe PDF.\n' >&2
  cat "$build_dir/chrome.log" >&2
  return 1
}

render_pdf recipes

# Use the PDF's named destinations when Poppler is installed. The page
# numbers occupy reserved space, so printing them cannot shift the recipes.
if command -v pdfinfo >/dev/null 2>&1 && pdfinfo -dests "$rendered_pdf" > "$build_dir/destinations"; then
  awk '
    $1 ~ /^[0-9]+$/ && $NF ~ /^"[[:alnum:]_-]+"$/ {
      id = substr($NF, 2, length($NF) - 2)
      printf "#table-of-contents ul ul a[href=\"#%s\"]::after { content: \"%d\"; }\n", id, $1
    }
  ' "$build_dir/destinations" > "$build_dir/page-numbers.css"
  if [ -s "$build_dir/page-numbers.css" ]; then
    cat "$build_dir/page-numbers.css" >> "$build_dir/print.css"
    render_pdf numbered
  fi
fi
cp "$rendered_pdf" "$output"
printf '%s\n' "$output"
