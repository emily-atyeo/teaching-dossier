// One-slide-at-a-time PDF viewer built on PDF.js (loaded from CDN).
(function () {
  "use strict";

  var PDFJS_VERSION = "4.10.38";
  var PDFJS_BASE = "https://cdn.jsdelivr.net/npm/pdfjs-dist@" + PDFJS_VERSION + "/build/";
  var SCALE = 2; // render at 2x so text stays sharp; CSS scales the canvas down

  var viewers = document.querySelectorAll(".pdf-slides[data-src]");
  if (!viewers.length) return;

  var libPromise = null;
  function loadPdfJs() {
    if (!libPromise) {
      libPromise = import(PDFJS_BASE + "pdf.min.mjs").then(function (lib) {
        lib.GlobalWorkerOptions.workerSrc = PDFJS_BASE + "pdf.worker.min.mjs";
        return lib;
      });
    }
    return libPromise;
  }

  function initViewer(root) {
    var canvas = root.querySelector("canvas");
    var ctx = canvas.getContext("2d");
    var prev = root.querySelector(".pdf-slides-prev");
    var next = root.querySelector(".pdf-slides-next");
    var counter = root.querySelector(".pdf-slides-counter");
    var textLayer = root.querySelector(".pdf-slides-text");
    var unit = root.dataset.unit || "slide";
    var Unit = unit.charAt(0).toUpperCase() + unit.slice(1);
    var deckTitle = root.getAttribute("aria-label");

    var pdf = null;
    var current = 1;
    var rendering = false;
    var pending = null;

    function updateControls() {
      // Shows "3 / 12"; screen readers hear "Slide 3 of 12".
      counter.innerHTML = '<span class="visually-hidden">' + Unit + ' </span>' + current +
        '<span aria-hidden="true"> / </span><span class="visually-hidden"> of </span>' + pdf.numPages;
      canvas.setAttribute("aria-label", deckTitle + ", " + unit + " " + current + " of " + pdf.numPages);
      prev.disabled = current <= 1;
      next.disabled = current >= pdf.numPages;
    }

    function render(num) {
      rendering = true;
      pdf.getPage(num).then(function (page) {
        var viewport = page.getViewport({ scale: SCALE });
        canvas.width = viewport.width;
        canvas.height = viewport.height;
        // The slide's text, for screen readers (the canvas itself is a picture)
        if (textLayer) {
          textLayer.textContent = "";
          page.getTextContent().then(function (tc) {
            if (num !== current) return;
            textLayer.textContent = tc.items.map(function (it) {
              return it.str + (it.hasEOL ? "\n" : "");
            }).join("").replace(/[ \t]+/g, " ").trim();
          }).catch(function () {});
        }
        return page.render({ canvasContext: ctx, viewport: viewport }).promise;
      }).then(function () {
        rendering = false;
        if (pending !== null) {
          var n = pending;
          pending = null;
          render(n);
        }
      });
      updateControls();
    }

    function go(num) {
      if (!pdf || num < 1 || num > pdf.numPages || num === current) return;
      current = num;
      if (rendering) pending = num;
      else render(num);
    }

    prev.addEventListener("click", function () { go(current - 1); });
    next.addEventListener("click", function () { go(current + 1); });

    // Arrow keys work whenever focus is inside this deck (click it or Tab to it).
    root.addEventListener("keydown", function (e) {
      if (e.key === "ArrowLeft") { go(current - 1); e.preventDefault(); }
      else if (e.key === "ArrowRight") { go(current + 1); e.preventDefault(); }
    });

    loadPdfJs()
      .then(function (lib) { return lib.getDocument(root.dataset.src).promise; })
      .then(function (doc) {
        pdf = doc;
        root.classList.add("is-ready");
        render(current);
      })
      .catch(function (err) {
        console.error("pdf-slides:", err);
        root.classList.add("is-error");
        counter.textContent = "Couldn't load slides. Use the download link below.";
      });
  }

  // Only fetch a deck once it's close to the viewport.
  if ("IntersectionObserver" in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          io.unobserve(entry.target);
          initViewer(entry.target);
        }
      });
    }, { rootMargin: "300px" });
    viewers.forEach(function (v) { io.observe(v); });
  } else {
    viewers.forEach(initViewer);
  }
})();
