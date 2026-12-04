#let author-mark(author, muted-color: rgb("#595959")) = {
  author.name
  if author.affiliations != () {
    h(1pt)
    text(fill: muted-color, weight: "regular")[#super[#author.affiliations.map(str).join(",")]]
  }
  if author.corresponding {
    h(1pt)
    text(fill: muted-color, weight: "regular")[#super[†]]
  }
}

#let render-article-body(
  title: none,
  subtitle: none,
  authors: (),
  affiliations: (),
  keywords: (),
  keywords-title: "Keywords",
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  lang: "en",
  region: none,
  font: none,
  fontsize: 12pt,
  title-size: 1.75em,
  subtitle-size: 1.1em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: none,
  caption-color: rgb("#254E70"),
  color-captions: true,
  muted-color: rgb("#595959"),
  accent-link-color: rgb("#005EA8"),
  line-numbers: false,
  line-number-step: 1,
  line-number-scope: "document",
  line-number-color: rgb("#595959"),
  mathfont: "New Computer Modern Math",
  codefont: none,
  sectionnumbering: none,
  linkcolor: none,
  citecolor: none,
  filecolor: none,
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  lof: false,
  lof-title: none,
  lot: false,
  lot-title: none,
  doc: none,
) = {
  let indent-next-par = state("jml-indent-next-par", false)

  set figure(gap: 1.05em)
  show figure.caption: it => align(
    left,
    block(width: 100%)[
      #let caption-body-color = if color-captions { caption-color } else { muted-color }
      #text(font: heading-family, size: fontsize * 0.9, fill: caption-body-color)[
        #text(fill: caption-color)[
          #strong[
            #it.supplement
            #context it.counter.display(it.numbering)
            #it.separator
          ]
        ]
        #it.body
      ]
    ],
  )
  // A `block` applied to the caption itself is absorbed by figure's
  // internal layout and never reaches the surrounding paragraph flow,
  // so symmetric vertical spacing is applied to the whole figure instead.
  show figure: it => {
    block(above: 2em, below: 2em, it)
    indent-next-par.update(true)
  }
  set text(lang: lang, size: fontsize, ..if region != none { (region: region) } else { (:) })
  set text(font: font) if font != none
  show math.equation: set text(font: mathfont) if mathfont != none
  show raw: set text(font: codefont) if codefont != none
  set heading(numbering: sectionnumbering)
  // `brand.yml` sets heading `par(leading: 0.5em)`, which tightens Typst's
  // default heading-to-paragraph gap; restore scholarly size and spacing scale.
  // Pandoc shifts Markdown headings by -1 for Typst (`##` -> level 1, `###` -> level 2, `####` -> level 3).
  // Size from `fontsize` rather than `em` so Typst's built-in heading scale does not compound.
  show heading: set par(justify: false)
  show heading.where(level: 1): set text(size: fontsize * 1.25)
  show heading.where(level: 1): set block(above: 1.6em, below: 0.7em)
  show heading.where(level: 2): set text(size: fontsize * 1.08)
  show heading.where(level: 2): set block(above: 1.35em, below: 0.6em)
  show heading.where(level: 3): set text(size: fontsize * 1.0, weight: 500, style: "italic")
  show heading.where(level: 3): set block(above: 1.15em, below: 0.5em)

  // Style Typst's semantic `title` element to match scholarly heading scale
  // while preserving PDF title tagging for PDF/UA-1. Reset size to `fontsize`
  // first so `title-size` (in `em`) does not compound on Typst's built-in title scale.
  show std.title: it => {
    set par(leading: 0.45em, justify: false)
    set text(font: heading-family) if heading-family != none
    set text(size: fontsize)
    set text(weight: heading-weight)
    set text(style: heading-style) if heading-style != "normal"
    set text(fill: heading-color) if heading-color != black
    text(size: title-size, tracking: -0.015em, it.body)
  }

  show link: set text(fill: rgb(content-to-string(linkcolor))) if linkcolor != none
  show ref: set text(fill: rgb(content-to-string(citecolor))) if citecolor != none
  // Underline external URL/mailto links so links are distinguishable without
  // relying on color alone (WCAG 1.4.1; #005EA8 vs #212121 is 2.43:1).
  show link: this => {
    if filecolor != none and type(this.dest) == label {
      text(this, fill: rgb(content-to-string(filecolor)))
    } else if type(this.dest) == str {
      underline(offset: 2pt, stroke: 0.5pt, this)
    } else {
      text(this)
    }
  }

  let has-title-block = title != none or authors != () or date != none or abstract != none or keywords != ()
  if has-title-block {
    place(
      top,
      float: true,
      scope: "parent",
      clearance: 10mm,
      block(below: 0em, width: 100%)[
        #set par(justify: false)
        #if title != none {
          align(left, block(width: 100%, above: 0em, below: 1em)[
            #std.title[#title #if thanks != none {
                footnote(thanks, numbering: "*")
                counter(footnote).update(n => n - 1)
              }]
            #(
              if subtitle != none {
                block(above: 1em, below: 0em)[
                  #set par(leading: 0.6em)
                  #set text(font: heading-family) if heading-family != none
                  #text(size: subtitle-size, weight: "regular", fill: muted-color)[#subtitle]
                ]
              }
            )
          ])
        }

        #if authors != () or date != none {
          block(
            width: 100%,
            above: 0em,
            below: 0em,
            stroke: (top: 0.5pt + rgb("#dee2e6"), bottom: 0.5pt + rgb("#dee2e6")),
            inset: (y: 1.05em),
          )[
            #if authors != () {
              block(width: 100%, above: 0em, below: 1.05em)[
                #set par(leading: 0.65em)
                #text(size: fontsize * 1.0, weight: 700)[
                  #for (index, author) in authors.enumerate() {
                    if index > 0 {
                      if index == authors.len() - 1 {
                        if authors.len() >= 3 [, and ] else [ and ]
                      } else [, ]
                    }
                    author-mark(author, muted-color: muted-color)
                  }
                ]
              ]

              if affiliations != () {
                block(width: 100%, above: 0em, below: 1em)[
                  #set text(size: fontsize * 0.88, fill: muted-color)
                  #set par(leading: 0.65em)
                  #grid(
                    columns: (auto, 1fr),
                    column-gutter: 0.35em,
                    row-gutter: 0.85em,
                    ..affiliations
                      .map(affiliation => (
                        text(fill: accent-link-color, weight: "bold")[#super[#affiliation.number]],
                        affiliation.text,
                      ))
                      .flatten(),
                  )
                ]
              }

              let corresponding-authors = authors.filter(author => author.corresponding)
              if corresponding-authors.len() > 0 {
                block(width: 100%, above: 0em, below: 0.85em)[
                  #set text(size: fontsize * 0.88, style: "italic", fill: muted-color)
                  #set par(leading: 0.6em)
                  #show link: set text(fill: muted-color)
                  #super[†] Corresponding author:
                  #for (index, author) in corresponding-authors.enumerate() {
                    if index > 0 [, ]
                    link("mailto:" + content-to-string(author.email))[#author.email]
                  }
                ]
              }
            }

            #if date != none {
              align(right)[
                #text(size: fontsize * 0.9, fill: muted-color)[Document rendered: #date]
              ]
            }
          ]
        }

        #if abstract != none {
          block(width: 100%, above: 1.25em, below: 0em)[
            #block(above: 0em, below: 0.4em)[
              #text(
                size: fontsize * 0.95,
                weight: 600,
                fill: heading-color,
                ..if heading-family != none { (font: heading-family) } else { (:) },
              )[#abstract-title]
            ]
            #set par(justify: true)
            #set text(size: fontsize * 0.92)
            #abstract
          ]
        }

        #if keywords != () {
          block(width: 100%, above: if abstract != none { 0.85em } else { 1.25em }, below: 0em)[
            #set text(size: fontsize * 0.88, fill: muted-color)
            #set par(leading: 0.6em, justify: false)
            #text(
              weight: 600,
              fill: heading-color,
              ..if heading-family != none { (font: heading-family) } else { (:) },
            )[#keywords-title:]
            #h(0.35em)
            #keywords.join(", ")
          ]
        }
      ],
    )
  }

  if toc {
    let outline-title = if toc_title == none { auto } else { toc_title }
    block(above: 0em, below: 2em)[
      #outline(title: outline-title, depth: toc_depth, indent: toc_indent)
    ]
  }

  if lof {
    block(above: 0em, below: 2em)[
      #outline(title: lof-title, target: figure.where(kind: "quarto-float-fig"))
    ]
  }

  if lot {
    block(above: 0em, below: 2em)[
      #outline(title: lot-title, target: figure.where(kind: "quarto-float-tbl"))
    ]
  }

  // Indent consecutive body paragraphs and paragraphs immediately following
  // figures or tables, while keeping the first paragraph after headings,
  // display equations, and lists flush left.
  set par(first-line-indent: 1.5em)
  show figure.caption: set par(first-line-indent: 0pt)
  show table: set par(first-line-indent: 0pt, justify: false)
  show footnote.entry: set par(first-line-indent: 0pt)
  // Booktabs-style table typography and rules: size from `fontsize` rather than
  // `em` so nested `gt` font-size rules do not compound.
  show table: set text(
    size: fontsize * 0.85,
    number-width: "tabular",
    ..if heading-family != none { (font: heading-family) } else { (:) },
  )
  show table.header: set text(fill: caption-color, weight: "bold")
  show table.cell.where(y: 0): set text(fill: caption-color, weight: "bold")
  set table.hline(stroke: 0.6pt + muted-color)
  show table: it => {
    block(
      stroke: (top: 1.1pt + heading-color, bottom: 1.1pt + heading-color),
      inset: (y: 0.6pt),
      it,
    )
    indent-next-par.update(true)
  }
  show heading: it => {
    indent-next-par.update(false)
    it
  }
  show list: it => {
    indent-next-par.update(false)
    it
  }
  show enum: it => {
    indent-next-par.update(false)
    it
  }
  show math.equation.where(block: true): it => {
    indent-next-par.update(false)
    it
  }
  show raw.where(block: true): it => {
    indent-next-par.update(false)
    it
  }
  show bibliography: it => {
    indent-next-par.update(false)
    it
  }
  show par: it => context {
    if indent-next-par.get() and par.first-line-indent.amount != 0pt {
      indent-next-par.update(false)
      par(first-line-indent: (amount: par.first-line-indent.amount, all: true), it.body)
    } else {
      it
    }
  }

  if line-numbers {
    let step = calc.max(1, line-number-step)
    let ln-numbering = n => if calc.rem(n, step) == 0 {
      text(
        size: fontsize * 0.75,
        fill: line-number-color,
        weight: "regular",
        style: "normal",
        number-width: "tabular",
        ..if heading-family != none { (font: heading-family) } else { (:) },
      )[#n]
    }
    set par.line(
      numbering: ln-numbering,
      // Use an absolute clearance derived from body fontsize so line numbers
      // align vertically across headings, body paragraphs, and captions.
      number-clearance: fontsize * 1.2,
      numbering-scope: line-number-scope,
    )
    // Suppress line numbers inside figure bodies (images, tables) and footnotes,
    // while keeping figure and table captions numbered for review references.
    show figure: set par.line(numbering: none)
    show figure.caption: set par.line(numbering: ln-numbering)
    show table: set par.line(numbering: none)
    show footnote.entry: set par.line(numbering: none)
    doc
  } else {
    doc
  }
}

#let article(
  title: none,
  subtitle: none,
  description: none,
  authors: (),
  affiliations: (),
  keywords: (),
  keywords-title: "Keywords",
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  cols: 1,
  lang: "en",
  region: none,
  font: none,
  fontsize: 11pt,
  title-size: 1.75em,
  subtitle-size: 1.1em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: none,
  caption-color: rgb("#254E70"),
  color-captions: true,
  muted-color: rgb("#595959"),
  accent-link-color: rgb("#005EA8"),
  line-numbers: false,
  line-number-step: 1,
  line-number-scope: "document",
  line-number-color: rgb("#595959"),
  mathfont: "New Computer Modern Math",
  codefont: none,
  // `none` leaves paragraph leading untouched, so brand.yml's
  // `typography.base.line-height` (applied via a `#set par(leading: ...)`
  // in the document header) takes effect. Pass a number here only to
  // explicitly override it with pandoc's linestretch * 0.65em convention.
  linestretch: none,
  sectionnumbering: none,
  linkcolor: none,
  citecolor: none,
  filecolor: none,
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  lof: false,
  lof-title: none,
  lot: false,
  lot-title: none,
  doc,
) = {
  // Normalize BCP 47 language tags (e.g., "en-GB" -> lang: "en", region: "GB")
  let lang-parts = if type(lang) == str { lang.split("-") } else { () }
  let resolved-lang = if lang-parts.len() >= 1 { lang-parts.at(0) } else { lang }
  let resolved-region = if region != none {
    region
  } else if lang-parts.len() >= 2 {
    lang-parts.at(1)
  } else if resolved-lang == "en" {
    "US"
  } else {
    none
  }

  set document(title: title, keywords: keywords)
  set document(description: description) if description != none
  set document(
    author: authors.map(author => content-to-string(author.name)),
  ) if authors != ()
  set par(justify: true)

  // Body content is emitted from inside the linestretch branches below so
  // that an explicit `leading` override (when linestretch is given) is
  // actually in scope for it; a `set` inside an `if` block in Typst does
  // not leak out to code that follows the block.
  let render-body = () => render-article-body(
    title: title,
    subtitle: subtitle,
    authors: authors,
    affiliations: affiliations,
    keywords: keywords,
    keywords-title: keywords-title,
    date: date,
    abstract-title: abstract-title,
    abstract: abstract,
    thanks: thanks,
    lang: resolved-lang,
    region: resolved-region,
    font: font,
    fontsize: fontsize,
    title-size: title-size,
    subtitle-size: subtitle-size,
    heading-family: heading-family,
    heading-weight: heading-weight,
    heading-style: heading-style,
    heading-color: heading-color,
    heading-line-height: heading-line-height,
    caption-color: caption-color,
    color-captions: color-captions,
    muted-color: muted-color,
    accent-link-color: accent-link-color,
    line-numbers: line-numbers,
    line-number-step: line-number-step,
    line-number-scope: line-number-scope,
    line-number-color: line-number-color,
    mathfont: mathfont,
    codefont: codefont,
    sectionnumbering: sectionnumbering,
    linkcolor: linkcolor,
    citecolor: citecolor,
    filecolor: filecolor,
    toc: toc,
    toc_title: toc_title,
    toc_depth: toc_depth,
    toc_indent: toc_indent,
    lof: lof,
    lof-title: lof-title,
    lot: lot,
    lot-title: lot-title,
    doc: doc,
  )

  if linestretch != none {
    set par(leading: linestretch * 0.65em)
    render-body()
  } else {
    render-body()
  }
}

#set table(inset: (x: 7pt, y: 4.5pt), stroke: none)
