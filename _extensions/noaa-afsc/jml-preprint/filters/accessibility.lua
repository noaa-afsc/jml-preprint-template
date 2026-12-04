-- Accessibility enhancements for jml-preprint (Typst & HTML):
-- 1. Math alt text via Span wrappers:
--      [$N_t = N_0 \exp(r t)$]{alt="Population size N at time t ..."}
--    In Typst, emits `#math.equation(block: ..., alt: "...", [ ... ])` for
--    PDF/UA-1 compliance. In HTML, strips the non-standard `alt` attribute from
--    `<span>` so MathJax v4 handles speech and Braille cleanly.
-- 2. Language metadata on Spans and Divs in Typst:
--      [mamíferos marinos]{lang="es"}  ->  #text(lang: "es")[mamíferos marinos]
--      ::: {lang="es"} ... :::         ->  #[#set text(lang: "es") ... ]
--    Pandoc's Typst writer drops `lang` attributes on spans/divs; propagating
--    them preserves screen-reader pronunciation and hyphenation in Tagged PDFs.

local function escape_typst_string(s)
  s = s:gsub("\\", "\\\\")
  s = s:gsub("“", '"'):gsub("”", '"')
  s = s:gsub("‘", "'"):gsub("’", "'")
  s = s:gsub('"', '\\"')
  s = s:gsub("\r?\n", " ")
  return s
end

local function format_typst_lang_args(lang_tag)
  local lang, region = lang_tag:match("^([A-Za-z]+)%-([A-Za-z][A-Za-z])$")
  if lang and region then
    return string.format(
      'lang: "%s", region: "%s"',
      escape_typst_string(lang:lower()),
      escape_typst_string(region:upper())
    )
  end
  return string.format('lang: "%s"', escape_typst_string(lang_tag))
end

local function extract_single_math(inlines)
  local math_el = nil
  for _, el in ipairs(inlines) do
    if el.t == "Math" then
      if math_el ~= nil then
        return nil
      end
      math_el = el
    elseif el.t ~= "Space" and el.t ~= "SoftBreak" then
      return nil
    end
  end
  return math_el
end

function Span(el)
  local alt = el.attributes["alt"]
  if alt and alt ~= "" then
    local math_el = extract_single_math(el.content)
    if math_el then
      if quarto.doc.is_format("typst") then
        local is_block = math_el.mathtype == "DisplayMath" and "true" or "false"
        local escaped_alt = escape_typst_string(alt)
        return {
          pandoc.RawInline(
            "typst",
            '#math.equation(block: ' .. is_block .. ', alt: "' .. escaped_alt .. '", ['
          ),
          math_el,
          pandoc.RawInline("typst", "])"),
        }
      elseif quarto.doc.is_format("html") then
        el.attributes["alt"] = nil
        local has_attrs = false
        for _ in pairs(el.attributes) do
          has_attrs = true
          break
        end
        if el.identifier == "" and #el.classes == 0 and not has_attrs then
          return math_el
        end
        return el
      end
    end
  end

  local lang = el.attributes["lang"]
  if lang and lang ~= "" and quarto.doc.is_format("typst") then
    local out = pandoc.List({
      pandoc.RawInline("typst", "#text(" .. format_typst_lang_args(lang) .. ")["),
    })
    out:extend(el.content)
    out:insert(pandoc.RawInline("typst", "]"))
    return out
  end

  return nil
end

function Div(el)
  local lang = el.attributes["lang"]
  if lang and lang ~= "" and quarto.doc.is_format("typst") then
    local out = pandoc.List({
      pandoc.RawBlock("typst", "#[\n#set text(" .. format_typst_lang_args(lang) .. ")"),
    })
    out:extend(el.content)
    out:insert(pandoc.RawBlock("typst", "]"))
    return out
  end
  return nil
end
