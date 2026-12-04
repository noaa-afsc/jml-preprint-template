# jml-preprint-template

GitHub template repository for accessible scientific Quarto documents styled with the [`noaa-afsc/jml-preprint`](https://github.com/noaa-afsc/jml-preprint) Quarto extension (`jml-preprint-html` and `jml-preprint-typst`).

## What's in This Template vs. the Extension

- **Managed by the `jml-preprint` extension** (`_extensions/noaa-afsc/jml-preprint/`): `brand.yml` WCAG 2.1 AA/AAA color palette and typography, HTML title block partial and SCSS (including Quarto 1.11 two-tone focus rings), MathJax v4 STIX2 header, Typst article partials (`line-numbers`, `lof`/`lot`, semantic `#title()` and PDF metadata), Lua filters (`filters/accessibility.lua` for math `alt` text, Typst `{lang="..."}` spans/divs, and HTML `gt` table `id`/`headers` sanitization; `filters/caption-style.lua` for `color-captions`), and default execution/citation/date options.
- **Managed in this template repository**:
  - `_quarto.yml` (`project: { type: default }` and `brand: _extensions/noaa-afsc/jml-preprint/brand.yml` so brand styling applies consistently under both `quarto render` and `quarto preview` / Positron's Preview button)
  - `report.qmd` (starter manuscript front matter with NOAA AFSC MML affiliation template, `pdf-standard: [a-2a, ua-1]`, and accessibility demonstrations)
  - `R/theme.R` (`preprint_brand_colors()`, `preprint_discrete_palette()`, `setup_preprint_knitr()`, `setup_preprint_ggplot()`, `theme_preprint_gt()`, `format_year()`)
  - `.github/workflows/section508.yml` (cross-platform Section 508 / WCAG 2.1 AA CI gate producing an archival `_508-evidence/` bundle)
  - `scripts/section508-audit.lua` and `scripts/check-brand-contrast.R` (source-level AST audit filter and `brand.yml` / `R/theme.R` WCAG contrast verifier)
  - `SECTION508.md` (Section 508 automation coverage map, local commands, and NOAA/NMFS sign-off guide)
  - `references.json` and `.gitignore`

## Requirements

- **Quarto `>= 1.11.0`** (includes Typst `>= 0.15.1`, multi-standard PDF/UA-1 + PDF/A-2a support, diagram `fig-alt`, two-tone focus rings, and `axe-core` integration)
- **Fonts**:
  - **HTML**: Loads `STIX Two Text` and `Source Sans 3` automatically from Google Fonts via `brand.yml`.
  - **Typst**: Uses `New Computer Modern` and `New Computer Modern Math` (bundled with Typst) and downloads `Source Sans 3` automatically from Google Fonts via `brand.yml` (cached under `.quarto/typst/fonts/`). Installing `Source Sans 3` locally is still recommended for full italic weights (e.g., `MediumItalic` headings and `BoldItalic` `gt` row groups), extended glyphs (such as Greek symbols and subscripts in tables), and offline renders.
  - **R plots (`ragg_png`)**: Requires `Source Sans 3` installed locally (system fonts only; does not read Quarto's Typst font cache).

## Starting a New Project

1. Click **Use this template** on GitHub (or clone this repository) and rename `report.qmd` to match your manuscript. If you rename `report.qmd`, update `env.MANUSCRIPT` at the top of `.github/workflows/section508.yml` (and add any manuscript-specific R packages there as needed).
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

Pull future styling and accessibility updates from `noaa-afsc/jml-preprint` into any project created from this template:

```bash
quarto update noaa-afsc/jml-preprint
```

## Accessibility & Validation

`report.qmd` targets WCAG 2.1 AA, Section 508, PDF/UA-1, and PDF/A-2a out of the box (`pdf-standard: [a-2a, ua-1]` is enabled under `jml-preprint-typst`).

- **Required alternative text under `pdf-standard: ua-1`**:
  - **Figures & diagrams**: Set `fig-alt` on code cells, images, and Mermaid/Graphviz diagrams.
  - **Display equations**: Use Quarto's native attribute syntax: `$$ ... $$ {#eq-model alt="Plain-language description"}`.
  - **Inline & unnumbered equations**: Wrap the formula in a span with `alt` (handled by `filters/accessibility.lua`): `[$N_t = N_0 \exp(r t)$]{alt="Plain-language description"}`.
  - **Language spans & divs**: Tag inline phrases or blocks in another language with `[...]{lang="es"}` or `::: {lang="es"}`.
- **PDF/UA & PDF/A validation**: Install veraPDF with `quarto install verapdf`; Quarto then automatically validates rendered PDFs whenever `pdf-standard` is set. Note that Adobe Acrobat Pro's Accessibility Checker uses Adobe's own rule set and reports a known false positive (*Lists → Lbl and LBody*) on Typst footnotes because Typst validly nests `<Lbl>` inside `<Note>` per PDF/UA-1 (see the [Typst accessibility guide](https://typst.app/docs/guides/accessibility/)); use cross-platform `verapdf` for authoritative PDF/UA-1 validation.
- **HTML validation (`axe-core`)**: Uncomment the `axe:` block under `jml-preprint-html` in `report.qmd` for interactive browser checks during authoring, or run headless desktop/mobile audits via `quarto call axe . --pages report.html` (requires Chrome or `quarto install chrome-headless-shell`).
- **Automated Section 508 CI & audit guide**: See [SECTION508.md](SECTION508.md) for the full cross-platform automation coverage map, source-level audit filter (`scripts/section508-audit.lua`), brand and plot palette contrast check (`scripts/check-brand-contrast.R`), GitHub Actions workflow (`.github/workflows/section508.yml`), and NOAA/NMFS sign-off workflow.
