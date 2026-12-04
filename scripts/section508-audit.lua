-- Section 508 / WCAG 2.1 AA source-level audit filter for Quarto documents.
--
-- Checks authoring-level requirements that PDF/UA validators cannot judge
-- (metadata completeness, heading hierarchy, descriptive link text, alt-text
-- hygiene, and diagram/equation alt coverage) and writes a human-review
-- evidence summary (`_508-evidence/section508-summary.md` by default).
--
-- Usage:
--   quarto render report.qmd --to jml-preprint-typst \
--     --lua-filter scripts/section508-audit.lua
--
-- Optional metadata overrides:
--   section508-report: "_508-evidence/section508-summary.md"
--   section508-strict: true   # exit non-zero when automated issues are found

local issues = {}
local headings = {}
local links = {}
local figures = {}
local equations = {}

local prev_level = 1
local has_title_meta = false

local bad_link_text = {
  ["here"] = true,
  ["click here"] = true,
  ["link"] = true,
  ["this link"] = true,
  ["more"] = true,
  ["read more"] = true,
  ["learn more"] = true,
  ["website"] = true,
  ["url"] = true,
}

local function trim(s)
  return (s or ""):match("^%s*(.-)%s*$")
end

local function escape_md_cell(s)
  return trim(s):gsub("|", "\\|"):gsub("\r?\n", " ")
end

local function extract_typst_alt(text)
  local start_pos = text:find('alt:%s*"')
  if not start_pos then
    return nil
  end
  local quote_pos = text:find('"', start_pos, true)
  if not quote_pos then
    return nil
  end
  local chars = {}
  local i = quote_pos + 1
  local len = #text
  while i <= len do
    local ch = text:sub(i, i)
    if ch == "\\" and i < len then
      table.insert(chars, text:sub(i + 1, i + 1))
      i = i + 2
    elseif ch == '"' then
      return table.concat(chars)
    else
      table.insert(chars, ch)
      i = i + 1
    end
  end
  return nil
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

local function check_alt_quality(label, alt)
  local cleaned = trim(alt)
  if cleaned == "" then
    table.insert(issues, label .. ": missing alternative text")
    return nil
  end
  local lower = cleaned:lower()
  if lower:match("^image of ") or lower:match("^picture of ") or lower:match("^graphic of ") then
    table.insert(issues, label .. ': redundant alt-text prefix ("' .. cleaned .. '")')
  elseif lower:match("^placeholder") or lower == "tbd" or lower == "todo" then
    table.insert(issues, label .. ': placeholder alt text ("' .. cleaned .. '")')
  elseif cleaned:match("^[^%s]+%.(png|jpe?g|gif|svg|pdf|webp)$") then
    table.insert(issues, label .. ': alt text appears to be a filename ("' .. cleaned .. '")')
  end
  return cleaned
end

local function audit_inlines_for_eq_alt(inlines)
  for i, el in ipairs(inlines) do
    if el.t == "Math" and el.mathtype == "DisplayMath" then
      -- Quarto cross-referenced display equations carry `{#eq-... alt="..."}` in
      -- following inline tokens before crossref runs.
      local tail_parts = {}
      for j = i + 1, math.min(#inlines, i + 40) do
        table.insert(tail_parts, pandoc.utils.stringify(inlines[j]))
        if tail_parts[#tail_parts]:find("}", 1, true) then
          break
        end
      end
      local tail = table.concat(tail_parts, " ")
      local eq_id = tail:match("{#(eq%-[%w%-_]+)")
      local eq_alt = tail:match('alt%s*=%s*"([^"]+)"') or tail:match("alt%s*=%s*'([^']+)'")
      if eq_id then
        local checked = check_alt_quality("Display equation @" .. eq_id, eq_alt)
        table.insert(equations, {
          kind = "Display (@" .. eq_id .. ")",
          alt = checked or "(missing)",
        })
      end
    end
  end
end

local function audit_doc(doc)
  local meta = doc.meta
  local report_path = "_508-evidence/section508-summary.md"
  local strict = true

  if meta["section508-report"] then
    report_path = pandoc.utils.stringify(meta["section508-report"])
  end
  if meta["section508-strict"] ~= nil then
    strict = meta["section508-strict"] ~= false
      and pandoc.utils.stringify(meta["section508-strict"]) ~= "false"
  end

  if meta.title and trim(pandoc.utils.stringify(meta.title)) ~= "" then
    has_title_meta = true
  else
    table.insert(issues, "Missing required YAML metadata: `title`")
  end

  if not meta.lang or trim(pandoc.utils.stringify(meta.lang)) == "" then
    table.insert(issues, "Missing required YAML metadata: `lang` (e.g., `lang: en`)")
  end

  if not meta.author and not meta["by-author"] then
    table.insert(issues, "Missing required YAML metadata: `author`")
  end

  -- Walk AST in reading order
  doc:walk({
    Header = function(el)
      local text = trim(pandoc.utils.stringify(el.content))
      if has_title_meta and el.level == 1 then
        table.insert(
          issues,
          string.format("Body heading uses level 1 (`# %s`); start body sections at `##` when `title` is set", text)
        )
      elseif el.level > prev_level + 1 then
        table.insert(
          issues,
          string.format("Skipped heading level: H%d -> H%d (`%s`)", prev_level, el.level, text)
        )
      end
      prev_level = el.level
      table.insert(headings, string.format("H%d: %s", el.level, text))
    end,

    Link = function(el)
      local target = trim(el.target)
      -- Skip internal anchors, footnotes, cross-refs, and mailto links
      if target == "" or target:sub(1, 1) == "#" or target:match("^mailto:") then
        return nil
      end
      local text = trim(pandoc.utils.stringify(el.content))
      local lower = text:lower()
      if text == "" then
        table.insert(issues, "Empty link text for target: " .. target)
      elseif bad_link_text[lower] then
        table.insert(issues, string.format('Non-descriptive link text "%s" -> %s', text, target))
      elseif lower:match("^https?://") and not target:match("doi%.org/") then
        table.insert(issues, "Bare URL used as link text (use descriptive text): " .. text)
      end
      table.insert(links, string.format("| %s | %s |", escape_md_cell(text), escape_md_cell(target)))
    end,

    Span = function(el)
      local math_el = extract_single_math(el.content)
      if math_el then
        local alt = el.attributes["alt"]
        local checked = check_alt_quality("Wrapped math (`" .. trim(math_el.text) .. "`)", alt)
        table.insert(equations, {
          kind = math_el.mathtype == "DisplayMath" and "Display (span)" or "Inline",
          alt = checked or "(missing)",
        })
      end
    end,

    Para = function(el)
      audit_inlines_for_eq_alt(el.content)
    end,

    Plain = function(el)
      audit_inlines_for_eq_alt(el.content)
    end,

    Image = function(el)
      local alt = el.attributes["alt"] or el.attributes["fig-alt"] or ""
      local label = "Image `" .. el.src .. "`"
      local checked = check_alt_quality(label, alt)
      table.insert(
        figures,
        string.format("| Image | `%s` | %s |", escape_md_cell(el.src), escape_md_cell(checked or "(missing)"))
      )
    end,

    CodeBlock = function(el)
      -- Capture Mermaid / Graphviz diagrams when filter runs pre-diagram rendering
      local is_diagram = false
      local diagram_type = nil
      for _, cls in ipairs(el.classes) do
        if cls == "mermaid" or cls == "dot" or cls == "graphviz" then
          is_diagram = true
          diagram_type = cls
          break
        end
      end
      if is_diagram then
        local fig_id = el.attributes["label"]
          or el.text:match("%%%%|%s*label:%s*([^\r\n]+)")
          or el.text:match("//|%s*label:%s*([^\r\n]+)")
          or diagram_type
        local alt = el.attributes["fig-alt"]
          or el.attributes["alt"]
          or el.text:match('%%%%|%s*fig%-alt:%s*"([^"]+)"')
          or el.text:match("%%%%|%s*fig%-alt:%s*'([^']+)'")
          or el.text:match('%%%%|%s*fig%-alt:%s*([^\r\n]+)')
          or el.text:match('//|%s*fig%-alt:%s*"([^"]+)"')
          or el.text:match("//|%s*fig%-alt:%s*([^\r\n]+)")
          or ""
        local checked = check_alt_quality("Diagram `" .. trim(fig_id) .. "`", alt)
        table.insert(
          figures,
          string.format(
            "| Diagram (%s) | `%s` | %s |",
            diagram_type,
            escape_md_cell(fig_id),
            escape_md_cell(checked or "(missing)")
          )
        )
      end
    end,

    RawInline = function(el)
      -- Capture Typst equations already rewritten by filters/accessibility.lua
      if el.format == "typst" and el.text:match("^#math%.equation%(") then
        local eq_alt = extract_typst_alt(el.text)
        local is_block = el.text:match("block:%s*true") ~= nil
        local kind = is_block and "Display (Typst)" or "Inline (Typst)"
        local checked = check_alt_quality(kind .. " equation", eq_alt or "")
        table.insert(equations, {
          kind = kind,
          alt = checked or "(missing)",
        })
      end
    end,
  })

  -- Ensure parent directory exists for the report file
  local parent_dir = report_path:match("^(.+)/[^/]+$")
  if parent_dir and parent_dir ~= "" then
    pandoc.system.make_directory(parent_dir, true)
  end

  local out = assert(io.open(report_path, "w"), "Unable to write Section 508 summary to " .. report_path)
  out:write("# Section 508 Source Audit Summary\n\n")
  out:write(string.format("- **Document title**: %s\n", meta.title and trim(pandoc.utils.stringify(meta.title)) or "(missing)"))
  out:write(string.format("- **Document language**: `%s`\n", meta.lang and trim(pandoc.utils.stringify(meta.lang)) or "(missing)"))
  out:write(string.format("- **Automated issues**: %d\n\n", #issues))

  if #issues > 0 then
    out:write("## Automated Issues\n\n")
    for _, msg in ipairs(issues) do
      out:write("- " .. msg .. "\n")
    end
    out:write("\n")
  else
    out:write("## Automated Checks\n\nAll source-level Section 508 checks passed with 0 issues.\n\n")
  end

  out:write("## Heading Outline\n\n")
  for _, h in ipairs(headings) do
    out:write("- " .. h .. "\n")
  end
  out:write("\n")

  out:write("## Figures and Diagrams (Alt-Text Quality Review)\n\n")
  if #figures > 0 then
    out:write("| Type | Source / Label | Alt Text |\n|---|---|---|\n")
    for _, f in ipairs(figures) do
      out:write(f .. "\n")
    end
  else
    out:write("_No figures or diagrams detected._\n")
  end
  out:write("\n")

  out:write("## Accessible Equations (Typst PDF/UA-1 Alt Text)\n\n")
  if #equations > 0 then
    out:write("| Kind | Alt Text |\n|---|---|\n")
    for _, eq in ipairs(equations) do
      out:write(string.format("| %s | %s |\n", escape_md_cell(eq.kind), escape_md_cell(eq.alt)))
    end
  else
    out:write("_No annotated equations detected._\n")
  end
  out:write("\n")

  out:write("## External Links\n\n")
  if #links > 0 then
    out:write("| Link Text | Target |\n|---|---|\n")
    for _, l in ipairs(links) do
      out:write(l .. "\n")
    end
  else
    out:write("_No external links detected._\n")
  end
  out:write("\n")

  out:write("## Remaining Manual Attestation (~10%)\n\n")
  out:write("- [ ] Each figure, diagram, and equation alt text accurately conveys the scientific takeaway.\n")
  out:write("- [ ] Plots do not rely on color alone (checked under color-vision deficiency simulation or grayscale).\n")
  out:write("- [ ] No images of text are used where native text could be typeset.\n")
  out:write("- [ ] Reading order across floats, tables, and footnotes spot-checked (e.g., Acrobat Pro + VoiceOver on macOS).\n")
  out:close()

  if #issues > 0 then
    io.stderr:write(string.format("Section 508 source audit failed with %d issue(s); see %s\n", #issues, report_path))
    for _, msg in ipairs(issues) do
      io.stderr:write("  - " .. msg .. "\n")
    end
    if strict then
      os.exit(1)
    end
  end

  return doc
end

return {
  { Pandoc = audit_doc },
}
