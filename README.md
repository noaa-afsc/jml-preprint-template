# jml-preprint-template

GitHub template repository for scientific Quarto documents styled with the `jml-preprint` Quarto extension (`jml-preprint-html` and `jml-preprint-typst`).

## What's in This Template vs. the Extension

- **Managed by the `jml-preprint` extension** (`_extensions/`): `brand.yml` colors/typography, HTML title block partial and SCSS, MathJax STIX2 header, Typst article partials and font/table rules, and default document execution/citation/date options.
- **Managed in this template repository**:
  - `_quarto.yml` (`project: { type: default }`, required to activate the extension's `brand.yml`)
  - `report.qmd` (starter manuscript front matter and NOAA AFSC MML affiliation template)
  - `R/theme.R` (`knitr` `ragg_png` + inline comma hook, `ggplot2` `Source Sans 3` theme, `theme_preprint_gt()` table helper, `format_year()`)
  - `references.json` and `.gitignore`

## Starting a New Project

1. Click **Use this template** on GitHub (or clone this repository) and rename `report.qmd` to match your manuscript.
2. Render HTML and Typst PDF outputs:
   ```bash
   quarto render report.qmd
   ```
   Or target a single format:
   ```bash
   quarto render report.qmd --to jml-preprint-html
   quarto render report.qmd --to jml-preprint-typst
   ```

## Updating Document Styling (`jml-preprint`)

Once `jml-preprint` is hosted on GitHub (replace `<owner>` with your GitHub username or organization):

1. Re-install once from GitHub (to switch the extension source from the initial local path):
   ```bash
   quarto add <owner>/jml-preprint
   ```
2. Thereafter, pull styling updates into any project created from this template with:
   ```bash
   quarto update <owner>/jml-preprint
   ```

## Font Prerequisites

- **HTML**: Loads `STIX Two Text` and `Source Sans 3` automatically from Google Fonts.
- **Typst**: Requires `New Computer Modern` and `New Computer Modern Math` installed locally (`Source Sans 3` is resolved via `brand.yml` / local installation).
- **R plots (`ragg_png`)**: Requires `Source Sans 3` installed locally.
