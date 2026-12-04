#!/usr/bin/env Rscript
# Verify that every color token in brand.yml and R/theme.R meets WCAG 2.1 AA
# contrast (>= 4.5:1 for normal text) against a white (#FFFFFF) background, and
# that preprint_brand_colors() in R/theme.R stays in sync with brand.yml.

resolve_brand_path <- function() {
  default_path <- "_extensions/noaa-afsc/jml-preprint/brand.yml"
  if (file.exists("_quarto.yml")) {
    q_lines <- readLines("_quarto.yml", warn = FALSE)
    m <- regexec('^brand:\\s*"?([^"#]+?)"?\\s*(#.*)?$', q_lines)
    matches <- regmatches(q_lines, m)
    for (parts in matches) {
      if (length(parts) >= 2 && nzchar(trimws(parts[2]))) {
        return(trimws(parts[2]))
      }
    }
  }
  default_path
}

brand_path <- resolve_brand_path()
theme_path <- file.path("R", "theme.R")
report_path <- file.path("_508-evidence", "brand-contrast.md")

if (!file.exists(brand_path)) {
  stop("Cannot find brand.yml at ", brand_path, call. = FALSE)
}

rel_luminance <- function(hex) {
  rgb <- grDevices::col2rgb(hex)[, 1] / 255
  lin <- ifelse(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  sum(c(0.2126, 0.7152, 0.0722) * lin)
}

contrast_ratio <- function(c1, c2 = "#FFFFFF") {
  l1 <- rel_luminance(c1)
  l2 <- rel_luminance(c2)
  (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
}

wcag_level <- function(ratios) {
  ifelse(ratios >= 7.0, "AAA", ifelse(ratios >= 4.5, "AA", "FAIL"))
}

# Parse color.palette hex entries from brand.yml without requiring extra packages
lines <- readLines(brand_path, warn = FALSE)
in_palette <- FALSE
tokens <- character()
hexes <- character()

for (ln in lines) {
  if (grepl("^\\s*palette:\\s*$", ln)) {
    in_palette <- TRUE
    next
  }
  if (in_palette) {
    if (grepl("^\\s{0,2}[A-Za-z0-9_-]+:", ln)) {
      break
    }
    m <- regexec('^\\s+([A-Za-z0-9_-]+):\\s*"?(#[0-9A-Fa-f]{6})"?', ln)
    parts <- regmatches(ln, m)[[1]]
    if (length(parts) == 3) {
      tokens <- c(tokens, parts[2])
      hexes <- c(hexes, toupper(parts[3]))
    }
  }
}

if (length(tokens) == 0) {
  stop("No hex palette entries found in ", brand_path, call. = FALSE)
}

brand_ratios <- vapply(hexes, contrast_ratio, numeric(1))
brand_pass <- brand_ratios >= 4.5
brand_levels <- wcag_level(brand_ratios)

failures <- character()
if (any(!brand_pass)) {
  failures <- c(
    failures,
    sprintf(
      "brand.yml %s (%s: %.2f:1)",
      tokens[!brand_pass],
      hexes[!brand_pass],
      brand_ratios[!brand_pass]
    )
  )
}

md_lines <- c(
  "# Brand & Plot Palette WCAG 2.1 Contrast Check",
  "",
  "Threshold: `>= 4.5:1` against `#FFFFFF` (WCAG 2.1 AA normal text; `>= 7.0:1` is AAA).",
  "",
  sprintf("## Brand Palette (`%s`)", brand_path),
  "",
  "| Token | Hex | Contrast vs. `#FFFFFF` | WCAG 2.1 Level | Status |",
  "|---|---|---:|---|---|",
  sprintf(
    "| `%s` | `%s` | %.2f:1 | %s | %s |",
    tokens,
    hexes,
    brand_ratios,
    brand_levels,
    ifelse(brand_pass, "PASS", "FAIL")
  )
)

# Verify R/theme.R parity with brand.yml and plot discrete palette contrast
theme_summary <- NULL
if (file.exists(theme_path)) {
  theme_env <- new.env(parent = globalenv())
  sys.source(theme_path, envir = theme_env)

  if (exists("preprint_brand_colors", envir = theme_env, mode = "function")) {
    theme_brand <- toupper(theme_env$preprint_brand_colors())
    expected_brand <- stats::setNames(hexes, gsub("-", "_", tokens))

    missing_keys <- setdiff(names(expected_brand), names(theme_brand))
    extra_keys <- setdiff(names(theme_brand), names(expected_brand))
    shared_keys <- intersect(names(expected_brand), names(theme_brand))
    mismatched_keys <- shared_keys[
      unname(theme_brand[shared_keys]) != unname(expected_brand[shared_keys])
    ]

    parity_issues <- character()
    if (length(missing_keys) > 0) {
      parity_issues <- c(
        parity_issues,
        sprintf("missing token(s): %s", paste(missing_keys, collapse = ", "))
      )
    }
    if (length(extra_keys) > 0) {
      parity_issues <- c(
        parity_issues,
        sprintf("extra token(s): %s", paste(extra_keys, collapse = ", "))
      )
    }
    if (length(mismatched_keys) > 0) {
      parity_issues <- c(
        parity_issues,
        sprintf(
          "%s (`brand.yml`=%s vs `R/theme.R`=%s)",
          mismatched_keys,
          unname(expected_brand[mismatched_keys]),
          unname(theme_brand[mismatched_keys])
        )
      )
    }

    md_lines <- c(
      md_lines,
      "",
      sprintf("## R Theme Palette Parity (`%s`)", theme_path),
      ""
    )
    if (length(parity_issues) == 0) {
      md_lines <- c(
        md_lines,
        sprintf(
          "- `preprint_brand_colors()` matches `%s` (%d/%d tokens): **PASS**",
          brand_path,
          length(expected_brand),
          length(expected_brand)
        )
      )
    } else {
      md_lines <- c(
        md_lines,
        sprintf(
          "- `preprint_brand_colors()` parity with `%s`: **FAIL** (%s)",
          brand_path,
          paste(parity_issues, collapse = "; ")
        )
      )
      failures <- c(
        failures,
        paste0("R/theme.R preprint_brand_colors() drift: ", parity_issues)
      )
    }
  }

  if (
    exists("preprint_discrete_palette", envir = theme_env, mode = "function")
  ) {
    plot_hexes <- toupper(theme_env$preprint_discrete_palette())
    plot_labels <- paste0("palette[", seq_along(plot_hexes), "]")
    plot_ratios <- vapply(plot_hexes, contrast_ratio, numeric(1))
    plot_pass <- plot_ratios >= 4.5
    plot_levels <- wcag_level(plot_ratios)

    if (any(!plot_pass)) {
      failures <- c(
        failures,
        sprintf(
          "R/theme.R %s (%s: %.2f:1)",
          plot_labels[!plot_pass],
          plot_hexes[!plot_pass],
          plot_ratios[!plot_pass]
        )
      )
    }

    md_lines <- c(
      md_lines,
      "",
      sprintf("## Plot Discrete Palette (`%s`)", theme_path),
      "",
      "| Slot | Hex | Contrast vs. `#FFFFFF` | WCAG 2.1 Level | Status |",
      "|---|---|---:|---|---|",
      sprintf(
        "| `%s` | `%s` | %.2f:1 | %s | %s |",
        plot_labels,
        plot_hexes,
        plot_ratios,
        plot_levels,
        ifelse(plot_pass, "PASS", "FAIL")
      )
    )
    theme_summary <- sprintf(
      " and %d/%d R/theme.R discrete plot hues",
      sum(plot_pass),
      length(plot_hexes)
    )
  }
}

dir.create(dirname(report_path), recursive = TRUE, showWarnings = FALSE)
writeLines(md_lines, report_path)

if (length(failures) > 0) {
  stop(
    "Palette contrast/parity check failed: ",
    paste(failures, collapse = "; "),
    call. = FALSE
  )
}

message(sprintf(
  "Palette contrast check passed (%d/%d brand.yml tokens%s >= 4.5:1; R/theme.R parity OK).",
  length(tokens),
  length(tokens),
  if (is.null(theme_summary)) "" else theme_summary
))
