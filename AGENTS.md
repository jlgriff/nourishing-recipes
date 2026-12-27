# Nourishing Recipes

- Read `CONTEXT` before editing recipes or changing the PDF layout.
- Keep all recipes in `recipes.md`. Preserve the supplied ingredient amounts, timings, temperatures, and instructions. Update the linked table of contents when adding, moving, or renaming recipes or categories.
- Run `./build-pdf.sh /tmp/nourishing-recipes.pdf` from the repository root to preview the whole collection. The script uses Pandoc and Chrome or Chromium.
- Check the rendered contents links, page breaks, and recipe text. Keep generated PDFs and temporary render files out of Git.
- Before committing, verify both the Git author and committer are `jlgriff <53009037+jlgriff@users.noreply.github.com>`. Set this identity in the repository's local Git config if needed; do not rely on Git's inferred machine identity.
- Always commit and push the repository changes you make before handing the task back.
