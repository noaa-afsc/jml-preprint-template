# Shared R runtime styling for jml-preprint scientific documents.
# Quarto extensions cannot inject R execution setup into a knitr session,
# so figure/table/knitr defaults live here and are sourced from report.qmd.

#' Return the jml-preprint WCAG 2.1 AA/AAA brand color palette
#'
#' Mirrors the palette tokens in `_extensions/noaa-afsc/jml-preprint/brand.yml`.
#'
#' @return A named character vector of hex colors.
preprint_brand_colors <- function() {
  c(
    body_text = "#212121",
    heading = "#1C2D42",
    caption = "#254E70",
    muted = "#595959",
    link = "#005EA8"
  )
}

#' Return a colorblind-safe, WCAG 2.1 AA-verified discrete palette for plots
#'
#' Every hue meets at least a 4.5:1 contrast ratio against `#FFFFFF`. Pair with
#' redundant encodings (line types, point shapes) for WCAG 1.4.1 compliance.
#'
#' @param n Optional number of colors to return (1 to 6). Defaults to all colors.
#' @return A character vector of hex colors.
preprint_discrete_palette <- function(n = NULL) {
  pal <- c(
    "#1C2D42",
    "#B55400",
    "#00726B",
    "#7A286B",
    "#005EA8",
    "#9E2A2B"
  )
  if (is.null(n)) {
    return(pal)
  }
  if (
    !is.numeric(n) ||
      length(n) != 1L ||
      is.na(n) ||
      !is.finite(n) ||
      n != trunc(n) ||
      n < 1L ||
      n > length(pal)
  ) {
    stop(
      sprintf("`n` must be a whole number between 1 and %d.", length(pal)),
      call. = FALSE
    )
  }
  pal[seq_len(as.integer(n))]
}

#' Configure knitr chunk device, inline number formatting, and numeric display
#'
#' @param digits Number of significant digits for printed output.
#' @param scipen Scientific notation penalty passed to `options()`.
setup_preprint_knitr <- function(digits = 2, scipen = 3) {
  knitr::opts_chunk$set(dev = "ragg_png")

  knitr::knit_hooks$set(
    inline = function(x) {
      if (!is.numeric(x)) {
        x
      } else {
        prettyNum(x, big.mark = ",")
      }
    }
  )

  options(scipen = scipen, digits = digits)
  invisible(TRUE)
}

#' Configure ggplot2 theme and text geom defaults to match jml-preprint
#'
#' @param base_size Base font size passed to `ggplot2::theme_minimal()`.
#' @param base_family Font family matching `brand.yml` headings/tables.
setup_preprint_ggplot <- function(
  base_size = 12,
  base_family = "Source Sans 3"
) {
  brand_cols <- preprint_brand_colors()

  ggplot2::theme_set(
    ggplot2::theme_minimal(base_size = base_size, base_family = base_family)
  )

  ggplot2::update_geom_defaults("text", list(family = base_family))
  ggplot2::update_geom_defaults("label", list(family = base_family))

  if (requireNamespace("ggrepel", quietly = TRUE)) {
    ggplot2::update_geom_defaults(
      ggrepel::GeomLabelRepel,
      list(family = base_family)
    )
    ggplot2::update_geom_defaults(
      ggrepel::GeomTextRepel,
      list(family = base_family)
    )
  }

  subtitle_el <- if (requireNamespace("ggtext", quietly = TRUE)) {
    ggtext::element_textbox_simple(
      color = brand_cols[["muted"]],
      margin = ggplot2::margin(t = 0, b = 12, r = 30)
    )
  } else {
    ggplot2::element_text(
      color = brand_cols[["muted"]],
      margin = ggplot2::margin(t = 0, b = 12)
    )
  }

  caption_el <- if (requireNamespace("ggtext", quietly = TRUE)) {
    ggtext::element_markdown(color = brand_cols[["muted"]])
  } else {
    ggplot2::element_text(color = brand_cols[["muted"]])
  }

  ggplot2::theme_update(
    plot.title.position = "plot",
    plot.caption.position = "plot",
    plot.title = ggplot2::element_text(
      face = "bold",
      color = brand_cols[["heading"]]
    ),
    plot.subtitle = subtitle_el,
    plot.caption = caption_el,
    panel.grid.minor = ggplot2::element_blank()
  )

  invisible(TRUE)
}

#' Apply booktabs-style brand typography and accent styling to a gt table
#'
#' @param gt_tbl A `gt_tbl` object created by `gt::gt()`.
#' @param accent_color Hex color for column labels, spanners, and row groups.
#' @param border_color Hex color for top and bottom booktabs rules.
#' @param rule_color Hex color for the midrule below column labels.
#' @param font_family Font family matching `brand.yml` table typography.
#' @param font_size Table font size (e.g., `gt::pct(85)`).
#' @param table_width Table width (e.g., `gt::pct(100)` or `gt::px(750)`).
theme_preprint_gt <- function(
  gt_tbl,
  accent_color = "#254E70",
  border_color = "#1C2D42",
  rule_color = "#595959",
  font_family = "Source Sans 3",
  font_size = gt::pct(85),
  table_width = gt::pct(100)
) {
  gt_tbl |>
    gt::tab_options(
      table.font.names = font_family,
      table.font.size = font_size,
      table.width = table_width,
      table.border.top.style = "solid",
      table.border.top.width = gt::px(1.5),
      table.border.top.color = border_color,
      table.border.bottom.style = "solid",
      table.border.bottom.width = gt::px(1.5),
      table.border.bottom.color = border_color,
      column_labels.border.top.style = "solid",
      column_labels.border.top.width = gt::px(1.5),
      column_labels.border.top.color = border_color,
      column_labels.border.bottom.style = "solid",
      column_labels.border.bottom.width = gt::px(1),
      column_labels.border.bottom.color = rule_color,
      table_body.border.top.style = "none",
      table_body.border.bottom.style = "solid",
      table_body.border.bottom.width = gt::px(1.5),
      table_body.border.bottom.color = border_color,
      table_body.hlines.style = "none",
      column_labels.padding = gt::px(6),
      data_row.padding = gt::px(4.5),
      column_labels.font.weight = "bold"
    ) |>
    gt::tab_style(
      style = gt::cell_text(color = accent_color),
      locations = list(gt::cells_column_labels(), gt::cells_column_spanners())
    ) |>
    gt::tab_style(
      style = gt::cell_text(
        color = accent_color,
        weight = "bold",
        style = "italic"
      ),
      locations = gt::cells_row_groups()
    )
}

#' Format a scalar whole-number year without thousands separators
#'
#' @param x A length-1 finite whole number representing a calendar year.
format_year <- function(x) {
  if (
    !is.numeric(x) ||
      length(x) != 1L ||
      is.na(x) ||
      !is.finite(x) ||
      x != trunc(x)
  ) {
    stop("Year values must be finite whole numbers.", call. = FALSE)
  }
  sprintf("%.0f", x)
}
