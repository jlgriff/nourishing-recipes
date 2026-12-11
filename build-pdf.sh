#!/bin/sh
set -eu

if [ "$#" -gt 1 ]; then
  printf 'Usage: %s [output.pdf]\n' "$0" >&2
  exit 2
fi

repo_dir=$(CDPATH='' cd "$(dirname "$0")" && pwd)
output=${1:-clean-recipes.pdf}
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

build_dir=$(mktemp -d /tmp/clean-recipes.XXXXXX)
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
body {
  max-width: 7in;
  margin: 2rem auto;
  padding: 0 1rem;
  color: #232823;
  font: 11pt/1.35 system-ui, sans-serif;
}
h1, h3 { font-family: Georgia, serif; color: #253c2e; line-height: 1.12; }
h1 { font-size: 36pt; margin: 0 0 0.7em; }
h2 { font-size: 13pt; color: #425d49; margin: 0 0 0.55em; }
h3 { font-size: 25pt; margin: 0 0 0.35em; }
h4 { font-size: 13pt; margin: 0.9em 0 0.3em; border-bottom: 1px solid #afaead; }
h5 { font-size: 11pt; margin: 0.55em 0 0.2em; }
p { margin: 0 0 0.55em; }
ul, ol { margin: 0 0 0.45em; padding-inline-start: 1.4em; }
li { margin: 0 0 0.12em; }
#table-of-contents ul ul { margin-top: 0.25em; }
a { color: #315642; text-underline-offset: 0.15em; }
@media print {
  body { max-width: none; margin: 0; padding: 0; font-size: 10.5pt; line-height: 1.27; }
  section.level2 + section.level2,
  section.level3 + section.level3 { break-before: page; }
  h1, h2, h3, h4, h5 { break-after: avoid; }
  li { break-inside: avoid; }
}
CSS

pandoc "$repo_dir/recipes.md" --from=gfm+gfm_auto_identifiers --to=html5 \
  --standalone --section-divs --metadata pagetitle='Clean Recipes' \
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
