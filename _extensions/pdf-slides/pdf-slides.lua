-- {{< slides "slides/deck.pdf" title="Optional title" >}}
-- Renders a one-slide-at-a-time PDF.js viewer plus a download link (HTML only).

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

    quarto.doc.add_html_dependency({
      name = "pdf-slides",
      version = "1.0.0",
      scripts = { { path = "pdf-slides.js", afterBody = true } },
      stylesheets = { "pdf-slides.css" },
    })

    local s, t = escape_attr(src), escape_attr(title)
    return pandoc.RawBlock("html", string.format([[
<div class="pdf-slides" data-src="%s" tabindex="0" role="region" aria-roledescription="slide viewer" aria-label="%s">
  <div class="pdf-slides-stage"><canvas aria-label="%s"></canvas></div>
  <div class="pdf-slides-controls">
    <button type="button" class="pdf-slides-prev" aria-label="Previous slide" disabled>&larr; Prev</button>
    <span class="pdf-slides-counter" aria-live="polite">&ndash; / &ndash;</span>
    <button type="button" class="pdf-slides-next" aria-label="Next slide" disabled>Next &rarr;</button>
  </div>
</div>
<p class="pdf-slides-download"><a href="%s">Download slides (PDF)</a></p>]], s, t, t, s))
  end,
}
