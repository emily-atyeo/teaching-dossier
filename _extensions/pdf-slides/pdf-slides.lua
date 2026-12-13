-- {{< slides "slides/deck.pdf" title="Optional title" >}}
-- Renders a one-slide-at-a-time PDF.js viewer plus a download link (HTML only).
-- Optional:
--   unit="page"        say "page" instead of "slide" (for documents, not decks)
--   portrait=true      narrower viewer for portrait pages
--   download="..."     link text (default "Download slides (PDF)")

local function escape_attr(s)
  return (s:gsub("&", "&amp;"):gsub('"', "&quot;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

return {
  ["slides"] = function(args, kwargs)
    if not quarto.doc.is_format("html") then
      return pandoc.Null()
    end

    local src = pandoc.utils.stringify(args[1] or "")
    if src == "" then
      error("slides shortcode: a PDF path is required")
    end
    local title = pandoc.utils.stringify(kwargs["title"] or "Slides")
    local unit = pandoc.utils.stringify(kwargs["unit"] or "")
    if unit == "" then unit = "slide" end
    local portrait = pandoc.utils.stringify(kwargs["portrait"] or "") == "true"
    local download = pandoc.utils.stringify(kwargs["download"] or "")
    if download == "" then download = "Download slides (PDF)" end

    quarto.doc.add_html_dependency({
      name = "pdf-slides",
      version = "1.1.0",
      scripts = { { path = "pdf-slides.js", afterBody = true } },
      stylesheets = { "pdf-slides.css" },
    })

    local s, t, u = escape_attr(src), escape_attr(title), escape_attr(unit)
    local cls = portrait and "pdf-slides portrait" or "pdf-slides"
    -- The canvas is an image named "Slide 3 of 12" (set by the script); the
    -- slide's own text follows it in a visually hidden block, so screen
    -- reader users get the content, not just the picture.
    return pandoc.RawBlock("html", string.format([[
<div class="%s" data-src="%s" data-unit="%s" tabindex="0" role="region" aria-roledescription="%s viewer" aria-label="%s">
  <div class="pdf-slides-stage">
    <canvas role="img" aria-label="%s"></canvas>
    <div class="pdf-slides-text visually-hidden"></div>
  </div>
  <div class="pdf-slides-controls">
    <button type="button" class="pdf-slides-prev" aria-label="Previous %s" disabled><span aria-hidden="true">&larr;</span> Previous</button>
    <span class="pdf-slides-counter" aria-live="polite">&ndash; / &ndash;</span>
    <button type="button" class="pdf-slides-next" aria-label="Next %s" disabled>Next <span aria-hidden="true">&rarr;</span></button>
  </div>
</div>
<p class="pdf-slides-download"><a href="%s">%s</a></p>]], cls, s, u, u, t, t, u, u, s, escape_attr(download)))
  end,
}
