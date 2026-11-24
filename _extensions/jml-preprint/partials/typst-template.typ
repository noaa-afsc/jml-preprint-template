#let author-mark(author) = {
  author.name
  if author.affiliations != () {
    super[ #author.affiliations.map(str).join(",") ]
  }
  if author.corresponding {
    super[†]
  }
}

#let render-article-body(
  title: none,
  subtitle: none,
  authors: (),
  affiliations: (),
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  lang: "en",
  region: "US",
  font: none,
  fontsize: 12pt,
  title-size: 1.5em,
  subtitle-size: 1.25em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: none,
  caption-color: rgb("#254E70"),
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
  doc: none,
) = {
  show figure.caption: it => align(
    left,
    block(width: 100%)[
      #text(font: heading-family, size: fontsize * 0.9, fill: caption-color)[
        #strong[
          #it.supplement
          #context it.counter.display(it.numbering)
          #it.separator
        ]
        #it.body
      ]
    ],
  )
  // A `block` applied to the caption itself is absorbed by figure's
  // internal layout and never reaches the surrounding paragraph flow,
  // so the extra spacing has to be applied to the whole figure instead.
  show figure: it => {
    if it.caption == none {
      it
    } else if it.caption.position == bottom {
      // Figure captions sit below the figure body; add space after
      // the whole figure so the caption doesn't crowd the following
      // paragraph.
      block(below: 2em, it)
    } else {
      // Table captions sit above the table body; add space before
      // the whole figure so the caption stands apart from the
      // preceding paragraph.
      block(above: 2em, it)
    }
  }
  set text(lang: lang, region: region, size: fontsize)
  set text(font: font) if font != none
  show math.equation: set text(font: mathfont) if mathfont != none
  show raw: set text(font: codefont) if codefont != none
  set heading(numbering: sectionnumbering)
  // `brand.yml` sets heading `par(leading: 0.5em)`, which tightens Typst's
  // default heading-to-paragraph gap; restore consistent spacing below headings.
  show heading: set block(below: 1em)
  show heading: set par(justify: false)

  show link: set text(fill: rgb(content-to-string(linkcolor))) if linkcolor != none
  show ref: set text(fill: rgb(content-to-string(citecolor))) if citecolor != none
  show link: this => {
    if filecolor != none and type(this.dest) == label {
      text(this, fill: rgb(content-to-string(filecolor)))
    } else {
      text(this)
    }
  }

  let has-title-block = title != none or authors != () or date != none or abstract != none
  if has-title-block {
    place(
      top,
      float: true,
      scope: "parent",
      clearance: 12mm,
      block(below: 0em, width: 100%)[
        #set par(justify: false)
        #if title != none {
          align(left, block(width: 100%)[
            #set block(inset: (top: 2em, bottom: 2em))
            #set par(leading: heading-line-height) if heading-line-height != none
            #set text(font: heading-family) if heading-family != none
            #set text(weight: heading-weight)
            #set text(style: heading-style) if heading-style != "normal"
            #set text(fill: heading-color) if heading-color != black
            #text(size: title-size)[#title #if thanks != none {
                footnote(thanks, numbering: "*")
                counter(footnote).update(n => n - 1)
              }]
            #(
              if subtitle != none {
                parbreak()
                text(size: subtitle-size)[#subtitle]
              }
            )
          ])
        }

        #if authors != () {
          align(left)[
            #for (index, author) in authors.enumerate() {
              if index > 0 {
                if index == authors.len() - 1 {
                  if authors.len() >= 3 [, and ] else [ and ]
                } else [, ]
              }
              author-mark(author)
            }
          ]

          if affiliations != () {
            v(0.6em)
            align(left)[
              #for affiliation in affiliations [
                #super[ #affiliation.number ] #affiliation.text \
              ]
            ]
          }

          let corresponding-authors = authors.filter(author => author.corresponding)
          if corresponding-authors.len() > 0 {
            v(0.4em)
            align(left)[
              #super[†] Corresponding author:
              #for (index, author) in corresponding-authors.enumerate() {
                if index > 0 [, ]
                link("mailto:" + content-to-string(author.email))[#author.email]
              }
            ]
          }
        }

        #if date != none {
          v(0.8em)
          align(right)[Document rendered: #date]
        }

        #v(0.6em)
        #line(length: 100%, stroke: 0.5pt + luma(150))

        #if abstract != none {
          block(inset: 2em)[
            #text(weight: "semibold")[#abstract-title] #h(1em) #abstract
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

  doc
}

#let article(
  title: none,
  subtitle: none,
  authors: (),
  affiliations: (),
  keywords: (),
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  cols: 1,
  lang: "en",
  region: "US",
  font: none,
  fontsize: 11pt,
  title-size: 1.5em,
  subtitle-size: 1.25em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: none,
  caption-color: rgb("#254E70"),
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
  doc,
) = {
  set document(title: title, keywords: keywords)
  set document(
    author: authors.map(author => content-to-string(author.name)).join(", ", last: " & "),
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
    date: date,
    abstract-title: abstract-title,
    abstract: abstract,
    thanks: thanks,
    lang: lang,
    region: region,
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
    doc: doc,
  )

  if linestretch != none {
    set par(leading: linestretch * 0.65em)
    render-body()
  } else {
    render-body()
  }
}

#set table(inset: 6pt, stroke: none)
