-- Used only by teaching-dossier-emily-atyeo.qmd (the PDF). The website never loads this file.
-- 1. Bold column headers in tables.
-- 2. Run-in labels ("Learning Goals." etc.) in italics instead of bold.
-- 3. Figure 1 is centered, and its page runs slightly deeper so that all of
--    "Research-Informed Teaching" fits on one page.
-- 4. Each lesson under "Sample Lessons" is kept on one page (lessonblock in the .qmd
--    header), with a thin rule between lessons.

local found = { learning_goals = false, part_1 = false, part_2 = false,
  figure_1 = false, lesson_blocks = false }

local run_in_labels = {
  ["Learning Goals."] = "learning_goals", ["Part 1."] = "part_1", ["Part 2."] = "part_2",
}

local function italic_labels(para)
  local first = para.content[1]
  if first and first.t == "Strong" then
    local name = run_in_labels[pandoc.utils.stringify(first)]
    if name then
      para.content[1] = pandoc.Emph(first.content)
      found[name] = true
      return para
    end
  end
end

local function bold_headers(tbl)
  for _, row in ipairs(tbl.head.rows) do
    for _, cell in ipairs(row.cells) do
      cell.contents = cell.contents:walk({
        Plain = function(p) return pandoc.Plain({ pandoc.Strong(p.content) }) end
      })
    end
  end
  return tbl
end

local function place_figure(doc)
  local heading
  for i, b in ipairs(doc.blocks) do
    if b.t == "Header" then heading = i end
    if heading and b.t == "Para" and b.content[1].t == "Image"
        and pandoc.utils.stringify(b):find("Figure 1.", 1, true) then
      doc.blocks:insert(i + 1, pandoc.RawBlock("latex", "\\end{center}"))
      doc.blocks:insert(i, pandoc.RawBlock("latex", "\\vspace{-10bp}\\begin{center}"))
      -- one extra line or so at the bottom of this page, so the caption fits
      doc.blocks:insert(heading, pandoc.RawBlock("latex", "\\par\\enlargethispage{16bp}"))
      found.figure_1 = true
      return doc
    end
  end
end

-- A block runs from a lesson's title to the next heading or raw LaTeX block
local function lesson_blocks(doc)
  local out = pandoc.Blocks({})
  local in_lessons, block_open = false, false
  local function close_block()
    if block_open then out:insert(pandoc.RawBlock("latex", "\\end{lessonblock}")) end
    block_open = false
  end
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" or (b.t == "RawBlock" and b.format:match("tex")) then close_block() end
    if in_lessons and b.t == "Header" and b.level == 2 then
      if found.lesson_blocks then out:insert(pandoc.RawBlock("latex", "\\lessonrule")) end
      out:insert(pandoc.RawBlock("latex", "\\begin{lessonblock}"))
      block_open = true
      found.lesson_blocks = true
      local title = pandoc.Inlines({ pandoc.RawInline("latex",
        "\\phantomsection\\label{" .. b.identifier .. "}\\lessontitle{") })
      title:extend(b.content)
      title:insert(pandoc.RawInline("latex", "}"))
      out:insert(pandoc.Plain(title))
    else
      if b.t == "Header" then in_lessons = b.identifier == "sample-lessons" end
      out:insert(b)
    end
  end
  close_block()
  doc.blocks = out
  return doc
end

-- Say so in the build output if the source text changes and a fix no longer applies
local function report(doc)
  for name, ok in pairs(found) do
    if not ok then io.stderr:write("pdf-only.lua: change not applied: " .. name .. "\n") end
  end
  return doc
end

return { { Para = italic_labels, Table = bold_headers }, { Pandoc = place_figure }, { Pandoc = lesson_blocks }, { Pandoc = report } }
