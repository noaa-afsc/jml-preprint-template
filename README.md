# jml-preprint-template

GitHub template repository for accessible scientific Quarto documents styled with the [`noaa-afsc/jml-preprint`](https://github.com/noaa-afsc/jml-preprint) Quarto extension (`jml-preprint-html` and `jml-preprint-typst`).

## What's in This Template vs. the Extension

- **Managed by the `jml-preprint` extension** (`_extensions/noaa-afsc/jml-preprint/`): `brand.yml` WCAG 2.1 AA/AAA color palette and typography, HTML title block partial and SCSS (including Quarto 1.11 two-tone focus rings), MathJax v4 STIX2 header, Typst article partials (`line-numbers`, `lof`/`lot`, semantic `#title()` and PDF metadata), Lua filters (`filters/accessibility.lua` for math `alt` text, Typst `{lang="..."}` spans/divs, and HTML `gt` table `id`/`headers` sanitization; `filters/caption-style.lua` for `color-captions`), and default execution/citation/date options.
- **Managed in this template repository**:
  - `_quarto.yml` (`project: { type: default }` and `brand: _extensions/noaa-afsc/jml-preprint/brand.yml` so brand styling applies consistently under both `quarto render` and `quarto preview` / Positron's Preview button)
  - `report.qmd` (starter manuscript front matter with NOAA AFSC MML affiliation template, `pdf-standard: [a-2a, ua-1]`, and accessibility demonstrations)
  - `R/theme.R` (`preprint_brand_colors()`, `preprint_discrete_palette()`, `setup_preprint_knitr()`, `setup_preprint_ggplot()`, `theme_preprint_gt()`, `format_year()`)
  - `DESCRIPTION` and `renv` (`renv.lock`, `renv/settings.json`, `renv/activate.R`, `.Rprofile`) managing R package dependencies in `explicit` mode
  - `.github/workflows/section508.yml` (cross-platform Section 508 / WCAG 2.1 AA CI gate producing `_508-evidence/` and auto-publishing to `gh-pages` on `main`)
  - `scripts/section508-audit.lua` and `scripts/check-brand-contrast.R` (source-level AST audit filter and `brand.yml` / `R/theme.R` WCAG contrast verifier)
  - `SECTION508.md` (Section 508 automation coverage map, local commands, and NOAA/NMFS sign-off guide)
  - `references.json` and `.gitignore` (ignores all Quarto rendered outputs such as `*.html`, `*.pdf`, `*_files/`, and `_508-evidence/` to prevent merge conflicts)

## Requirements

- **R `>= 4.6.1`** (matching `renv.lock`; Positron and GitHub Actions read the R version directly from `renv.lock`)
- **Quarto `>= 1.11.0`** (includes Typst `>= 0.15.1`, multi-standard PDF/UA-1 + PDF/A-2a support, diagram `fig-alt`, two-tone focus rings, and `axe-core` integration)
- **Fonts**:
  - **HTML**: Loads `STIX Two Text` and `Source Sans 3` automatically from Google Fonts via `brand.yml`.
  - **Typst**: Uses `New Computer Modern` and `New Computer Modern Math` (bundled with Typst) and downloads `Source Sans 3` automatically from Google Fonts via `brand.yml` (cached under `.quarto/typst/fonts/`). Installing `Source Sans 3` locally is still recommended for full italic weights (e.g., `MediumItalic` headings and `BoldItalic` `gt` row groups), extended glyphs (such as Greek symbols and subscripts in tables), and offline renders.
  - **R plots (`ragg_png`)**: Requires `Source Sans 3` installed locally (system fonts only; does not read Quarto's Typst font cache).

## Starting a New Project

1. Click **Use this template** on GitHub and clone the new repository locally (in Positron: **Workspaces: New Folder from Git...**).
2. Open the folder in Positron and restore the project's R library in the R Console:
   ```r
   renv::restore()
   ```
   *(If you use a different R version locally than recorded in `renv.lock`, update `renv.lock` with `renv::snapshot()` once you have verified the render so CI matches your team's R version.)*
3. Rename `report.qmd` if desired. If you rename `report.qmd`, update `env.MANUSCRIPT` at the top of `.github/workflows/section508.yml`.
4. Render HTML and Typst PDF outputs locally:
   ```bash
   quarto render report.qmd
   ```
   Or target a single format:
   ```bash
   quarto render report.qmd --to jml-preprint-html
   quarto render report.qmd --to jml-preprint-typst
   ```
   Rendered files (`*.html`, `*.pdf`, `*_files/`) are gitignored by default so collaborators never hit merge conflicts on generated artifacts.

## Collaborating with `renv` (`explicit` mode) and `DESCRIPTION`

This template uses **`renv` in `explicit` mode** (`renv/settings.json`), which means `DESCRIPTION` is the single list of packages required by the manuscript (`Imports:`). Exploratory scripts or one-off console packages will **not** accidentally enter `renv.lock`.

### When you pull changes from collaborators

If `DESCRIPTION` or `renv.lock` changed in a pull or PR, run:

```r
renv::restore()
```

### When you need to add or update an R package

1. Add the package name under `Imports:` in `DESCRIPTION` (alphabetical order keeps diffs clean).
2. Install it into the project library using Positron's **Packages** pane (which automatically uses `renv`) or in the R Console:
   ```r
   renv::install("dplyr")
   ```
3. Update `renv.lock` (Positron can also do this automatically when `packages.r.renvAutoSnapshot` is enabled):
   ```r
   renv::snapshot()
   ```
   Confirm `renv::status()` reports no issues, then commit **both** `DESCRIPTION` and `renv.lock` (keep `renv/library/` untracked—it is ignored by `renv/.gitignore`).

### Updating R versions or package repositories

- `renv.lock` uses [Posit Public Package Manager (P3M)](https://packagemanager.posit.co/) so Linux CI runners download precompiled binaries instead of compiling from source.
- In GitHub Actions, `r-lib/actions/setup-r@v2` is configured with `r-version: "renv"`, automatically installing whichever R version is recorded in `renv.lock`, and `pak::pkg_sysreqs("local::.")` automatically installs any Ubuntu system libraries required by packages in `DESCRIPTION`.

## GitHub Actions CI/CD & GitHub Pages

The workflow in `.github/workflows/section508.yml` runs two jobs:

1. **`section508` (runs on pull requests, pushes to `main`, and manual dispatches)**:
   Restores `renv.lock`, installs Ubuntu system dependencies from `DESCRIPTION`, verifies `brand.yml` and `R/theme.R` WCAG contrast, renders both `jml-preprint-html` and `jml-preprint-typst`, runs `scripts/section508-audit.lua`, validates the PDF with `verapdf`, audits the HTML with `axe-core`, and uploads the `section508-evidence` artifact.
2. **`publish` (runs only on `main` after `section508` succeeds)**:
   Stages `<stem>.html` (and `index.html`), `<stem>_files/`, `<stem>.pdf`, and `.nojekyll`, and deploys them to the `gh-pages` branch via `peaceiris/actions-gh-pages@v4`.

**Notes for new repositories:**

- **One-time GitHub Pages setup**: After your first push to `main` creates the `gh-pages` branch, go to **Settings → Pages → Build and deployment**, set **Source** to **Deploy from a branch**, and select **`gh-pages`** / **`/(root)`**. Subsequent pushes to `main` update the published site automatically.
- **Drafting in private repositories**: Pushing to `gh-pages` succeeds even while a repository is private on a free GitHub account. Once the repository is made public (and `gh-pages` is selected under **Settings → Pages**), the site goes live automatically.
- **Organization workflow permissions**: On organizations that restrict `GITHUB_TOKEN` globally, verify under **Settings → Actions → General → Workflow permissions** that workflows are allowed read/write access (or approve write permissions) if `publish` reports a 403 error.
- **Heavy or credentialed analyses**: If your manuscript later adds long-running MCMC models (`brms`) or private cloud data (`gs://`) that should not execute on GitHub runners, enable Quarto's `execute: { freeze: auto }` in `_quarto.yml` and commit `_freeze/`.

### Optional: Switching to Native GitHub Actions Pages

If you prefer artifact-based deployment without a `gh-pages` branch:

1. In GitHub **Settings → Pages → Build and deployment → Source**, choose **GitHub Actions**.
2. In `.github/workflows/section508.yml`, replace the `publish` job's `contents: write` + `peaceiris/actions-gh-pages@v4` step with `permissions: { pages: write, id-token: write }`, `environment: { name: github-pages, url: "${{ steps.deployment.outputs.page_url }}" }`, `actions/upload-pages-artifact@v3` (`path: _site`), and `actions/deploy-pages@v4` (`id: deployment`).
3. Delete the `gh-pages` branch if one exists (`git push origin --delete gh-pages`).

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
