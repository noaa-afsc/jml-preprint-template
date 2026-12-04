# Section 508 Accessibility Automation Guide

This document describes how `jml-preprint-template` automates as much of **Revised Section 508** and **WCAG 2.1 Level AA** verification as possible across **macOS and Linux CI**, with no dependency on Windows-only desktop tools.

Because federal guidance (**OMB M-24-08**, referenced on Section508.gov) directs agencies to prioritize HTML alongside PDF, this template treats the single Quarto manuscript (`.qmd` + `R/theme.R` + `brand.yml`) and both rendered targets (`jml-preprint-html` + `jml-preprint-typst`) as one verifiable pipeline. Together, the automated gates below cover roughly **85–90% of Section 508 checklist requirements** and generate a reproducible evidence bundle (`_508-evidence/`) that reduces final sign-off to a focused manual attestation.

---

## Automation Coverage Map

| Section 508 / WCAG Area | Enforcement | Cross-Platform Tooling |
| --- | --- | --- |
| PDF tag tree, reading-order structure, `/Lang`, document title, XMP metadata, artifacts (line numbers, headers/footers, rules), Unicode mapping, embedded fonts, semantic table headers, presence of alt text on all images, diagrams, and equations | **Hard fail on render & CI** | Typst `pdf-standard: [a-2a, ua-1]` + `verapdf` (`ua1`, `2a`) |
| HTML WCAG 2.0 / 2.1 AA (color contrast, ARIA labels, semantic lists, keyboard-focusable scroll containers, focus ring, alt attributes, `320px` reflow) | **Hard fail in CI** | `quarto call axe --fail-on serious` (`1440×900` & `320×568`) |
| Required metadata (`title`, `lang`, `author`), sequential heading hierarchy (no skipped levels or body `<h1>`), descriptive external link text (no `"click here"` or bare URLs), alt-text hygiene (no filenames, placeholders, or `"image of ..."` prefixes), diagram/equation alt-text inventory | **Hard fail in CI** | [`scripts/section508-audit.lua`](scripts/section508-audit.lua) |
| Brand palette (`brand.yml`) and plot discrete palette (`R/theme.R`) WCAG 2.1 AA contrast (`>= 4.5:1` against `#FFFFFF`) + palette parity | **Hard fail in CI** | [`scripts/check-brand-contrast.R`](scripts/check-brand-contrast.R) |
| Archival compliance reports & sign-off evidence bundle | **Archived CI artifact** | `.github/workflows/section508.yml` (`_508-evidence/` + GitHub Job Summary) |
| **Remaining human-only attestation (~10%)** | **Pre-filled checklist** | Scientific accuracy of alt text, colorblind-safe clarity inside custom plots, no images of text, and reading-order spot check (macOS: Adobe Acrobat Pro + VoiceOver) |

---

## Tooling Choices (macOS & Linux CI First)

- **Typst `pdf-standard: [a-2a, ua-1]` + `verapdf`**: Typst 0.15 validates PDF/UA-1 and PDF/A-2a rules at compile time (failing immediately if any image, diagram, or equation lacks alternative text), and Quarto automatically invokes `verapdf` post-render. In CI, `verapdf` also exports standalone HTML and JSON compliance reports (`verapdf-ua1.html`, `verapdf-2a.html`, `verapdf-ua1.json`) for agency clearance records.
- **`quarto call axe` (`axe-core`)**: Scans rendered HTML headlessly at both desktop (`1440×900`) and WCAG 1.4.10 mobile reflow (`320×568`) viewports, failing CI on any `serious` or `critical` violation.
- **Source-level AST audit (`scripts/section508-audit.lua`)**: Catches authoring defects that PDF/UA structural checkers cannot judge (skipped heading levels, bare URLs or `"click here"` link text, placeholder or filename alt text) and writes `_508-evidence/section508-summary.md` containing a clean table of every figure, diagram, equation, and external link for rapid human review.
- **Brand & plot palette check (`scripts/check-brand-contrast.R`)**: Computes exact WCAG 2.1 relative luminance ratios against `#FFFFFF` for every token in `brand.yml` and every hue in `preprint_discrete_palette()` (`R/theme.R`), and verifies `preprint_brand_colors()` matches `brand.yml`, preventing contrast regressions or palette drift.
- **Why PAC 2026 is not used**: Although PAC 2026 includes a PDF WCAG tab, it is a Windows-only desktop application and cannot be automated on macOS developer machines or Linux CI runners. Instead:
  - Template-level PDF color contrast is enforced by construction through `brand.yml` and `R/theme.R` (`scripts/check-brand-contrast.R`, all brand tokens `>= 6.63:1` and all discrete plot hues `>= 4.5:1` on `#FFFFFF`, plus underlined external links in Typst and HTML for WCAG 1.4.1).
  - Structural PDF/UA-1 and PDF/A-2a conformance is enforced cross-platform via Typst + `verapdf`.
  - If PDF-level text contrast scanning is ever required in Java/Linux CI beyond `brand.yml` and `R/theme.R`, the open-source `veraPDF-wcag-algs` library (https://github.com/veraPDF/veraPDF-wcag-algs) provides programmatic contrast and structure-tree heuristics on top of PDF/UA-1.
  - On macOS, final manual spot-checks can use **Adobe Acrobat Pro + VoiceOver** (noting Typst's documented Acrobat false positive on footnotes—*"Lbl and LBody must be children of LI"*—which is expected even in valid PDF/UA-1 output).

---

## Configuring After Creating a Project

When you create a manuscript repository from `jml-preprint-template`:

1. If you rename `report.qmd`, update `env.MANUSCRIPT` at the top of `.github/workflows/section508.yml`.
2. Add any additional R packages required by your manuscript to `Imports:` in `DESCRIPTION`, install them, and run `renv::snapshot()` so `.github/workflows/section508.yml` restores them automatically via `renv.lock` (with Ubuntu system dependencies resolved from `DESCRIPTION`).

---

## Running Checks Locally

Prerequisites (one-time setup):

```bash
quarto install verapdf
quarto install chrome-headless-shell   # optional if Chrome is already installed
```

Run the full automated suite locally (replacing `report.qmd` / `report.html` if you renamed your manuscript):

```bash
# 1. Verify brand.yml and R/theme.R color contrast (>= 4.5:1 on #FFFFFF) and parity
Rscript scripts/check-brand-contrast.R

# 2. Render HTML and PDF/UA-1 + PDF/A-2a with the source audit filter
quarto render report.qmd --to jml-preprint-html
quarto render report.qmd --to jml-preprint-typst --lua-filter scripts/section508-audit.lua

# 3. Run HTML WCAG checks at 1440x900 and 320x568
quarto call axe . --pages report.html --fail-on serious --report _508-evidence/axe-report.md
```

Generated reports are written to `_508-evidence/` (ignored by Git):

- `_508-evidence/brand-contrast.md` — WCAG 2.1 luminance contrast tables for `brand.yml` and `R/theme.R`
- `_508-evidence/section508-summary.md` — automated source audit, heading outline, figure/equation alt-text inventory, external links, and the 4-item manual attestation checklist
- `_508-evidence/axe-report.md` — `axe-core` HTML audit report across desktop and 320px reflow viewports
- `_508-evidence/verapdf-ua1.html`, `verapdf-2a.html`, `verapdf-ua1.json` — generated in CI by `.github/workflows/section508.yml`

---

## Practical Sign-Off Workflow for NOAA/NMFS Manuscripts

1. **Gate every PR in CI** (`.github/workflows/section508.yml`): No manuscript update reaches review with PDF/UA-1, PDF/A-2a, HTML `axe-core`, contrast, heading, or link defects.
2. **Rely on the pre-certified `brand.yml` and `R/theme.R` palettes for contrast**: All five brand tokens exceed WCAG 2.1 AA (`6.63:1` to `16.10:1` against `#FFFFFF`), all six `preprint_discrete_palette()` plot hues meet `>= 4.5:1`, and prose links are underlined in both formats—narrowing manual visual review to custom author figures and tables.
3. **Publish HTML alongside PDF (OMB M-24-08)**: Providing `jml-preprint-html` alongside `jml-preprint-typst` satisfies responsive reflow and user text-spacing criteria (WCAG 1.4.10 / 1.4.12) that PDF viewers do not reliably implement, while the Typst PDF delivers archival PDF/A-2a + PDF/UA-1 fidelity.
4. **Archive the CI evidence bundle with human attestation**: Download the `section508-evidence` artifact from GitHub Actions, review the alt-text inventory in `section508-summary.md`, complete the four manual checkboxes (alt-text accuracy, colorblind-safe plots, no images of text, Acrobat + VoiceOver reading-order spot check), and file the packet with internal clearance records.
