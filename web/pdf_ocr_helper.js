/*
 * Browser-side scanned PDF rendering & OCR helper for MyMoney (Flutter Web).
 *
 * Lazily loads pdf.js and tesseract.js only when a scanned/image-only PDF
 * actually needs OCR, caches the open PDF document and Tesseract worker across
 * pages for speed, enforces timeouts so offline/blocked networks fail fast, and
 * releases all memory cleanly on dispose().
 */
(function () {
  'use strict';

  var PDFJS_URL =
    'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js';
  var PDFJS_WORKER_URL =
    'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
  var TESSERACT_URL =
    'https://cdn.jsdelivr.net/npm/tesseract.js@5/dist/tesseract.min.js';
  var SCRIPT_TIMEOUT_MS = 20000;
  var MAX_RENDER_WIDTH_PX = 3000;
  var MAX_RENDER_HEIGHT_PX = 3200;
  var RENDER_SCALE = 2.25;
  var LANDSCAPE_RENDER_SCALE = 3.2;
  var CROP_PADDING_PX = 48;
  var MIN_CROP_SAVINGS_RATIO = 0.15;
  var BLANK_PAGE_INK_RATIO = 0.0002;

  // Precomputed contrast stretch LUT (45..235 -> 0..255) for fast integer preprocessing.
  var CONTRAST_LUT = (function () {
    var lut = new Uint8Array(256);
    for (var i = 0; i < 256; i++) {
      if (i >= 235) {
        lut[i] = 255;
      } else if (i <= 45) {
        lut[i] = 0;
      } else {
        lut[i] = Math.round(((i - 45) / (235 - 45)) * 255);
      }
    }
    return lut;
  })();

  var scriptPromises = Object.create(null);
  var activePdfDoc = null;
  var activePdfFingerprint = null;
  var activeWorker = null;
  var activeCanvas = null;
  var activeCropCanvas = null;
  var activeSessionId = 0;

  function loadScript(url) {
    if (scriptPromises[url]) return scriptPromises[url];
    scriptPromises[url] = new Promise(function (resolve, reject) {
      var settled = false;
      var timer = setTimeout(function () {
        if (settled) return;
        settled = true;
        delete scriptPromises[url];
        reject(new Error('Timed out loading script: ' + url));
      }, SCRIPT_TIMEOUT_MS);

      var script = document.createElement('script');
      script.src = url;
      script.async = true;
      script.crossOrigin = 'anonymous';
      script.onload = function () {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        resolve();
      };
      script.onerror = function () {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        delete scriptPromises[url];
        reject(new Error('Failed to load script: ' + url));
      };
      document.head.appendChild(script);
    });
    return scriptPromises[url];
  }

  function fingerprintBytes(bytes) {
    var len = bytes.length;
    var sum = len;
    var step = Math.max(1, Math.floor(len / 64));
    for (var i = 0; i < len; i += step) {
      sum = ((sum << 5) - sum + bytes[i]) | 0;
    }
    return len + ':' + (sum >>> 0);
  }

  async function ensureLibraries() {
    if (!window.pdfjsLib) {
      await loadScript(PDFJS_URL);
    }
    if (!window.pdfjsLib) {
      throw new Error('pdf.js did not initialize.');
    }
    if (
      window.pdfjsLib.GlobalWorkerOptions &&
      !window.pdfjsLib.GlobalWorkerOptions.workerSrc
    ) {
      window.pdfjsLib.GlobalWorkerOptions.workerSrc = PDFJS_WORKER_URL;
    }

    if (!window.Tesseract) {
      await loadScript(TESSERACT_URL);
    }
    if (!window.Tesseract || typeof window.Tesseract.createWorker !== 'function') {
      throw new Error('tesseract.js did not initialize.');
    }
  }

  async function ensurePdfDoc(uint8Bytes, sessionId) {
    var fp = fingerprintBytes(uint8Bytes);
    if (activePdfDoc && activePdfFingerprint === fp) {
      return activePdfDoc;
    }
    if (activePdfDoc) {
      try {
        await activePdfDoc.destroy();
      } catch (_) {}
      activePdfDoc = null;
      activePdfFingerprint = null;
    }
    // Pass a copy because pdf.js transfers/detaches the underlying buffer.
    var copy = new Uint8Array(uint8Bytes);
    var loadingTask = window.pdfjsLib.getDocument({ data: copy });
    var doc = await loadingTask.promise;
    if (sessionId !== activeSessionId) {
      try {
        await doc.destroy();
      } catch (_) {}
      return null;
    }
    activePdfDoc = doc;
    activePdfFingerprint = fp;
    return doc;
  }

  async function ensureWorker(sessionId) {
    if (activeWorker) return activeWorker;
    var worker = await window.Tesseract.createWorker('eng', 1, {
      logger: function () {},
    });
    if (sessionId !== activeSessionId) {
      try {
        await worker.terminate();
      } catch (_) {}
      return null;
    }
    try {
      await worker.setParameters({
        // PSM 6 (single uniform block) keeps table rows left-to-right instead
        // of splitting Date / Narration / Amount into separate vertical columns.
        tessedit_pageseg_mode: '6',
        preserve_interword_spaces: '1',
      });
    } catch (_) {
      // Optional parameters; continue with defaults if unsupported.
    }
    activeWorker = worker;
    return worker;
  }

  function preprocessAndMeasureCanvas(canvas, ctx) {
    var width = canvas.width;
    var height = canvas.height;
    if (width <= 0 || height <= 0) {
      return { isBlank: true, bounds: null };
    }
    try {
      var imgData = ctx.getImageData(0, 0, width, height);
      var data = imgData.data;
      var lut = CONTRAST_LUT;
      var minX = width;
      var minY = height;
      var maxX = -1;
      var maxY = -1;
      var inkPixels = 0;

      // Single-pass integer luminance contrast stretch + ink bounding-box scan
      // for fast blank-page detection and safe white-margin trimming.
      for (var y = 0; y < height; y++) {
        var rowOffset = y * width * 4;
        for (var x = 0; x < width; x++) {
          var i = rowOffset + x * 4;
          var lum = (77 * data[i] + 150 * data[i + 1] + 29 * data[i + 2]) >> 8;
          var v = lut[lum];
          data[i] = v;
          data[i + 1] = v;
          data[i + 2] = v;
          if (v < 245) {
            inkPixels++;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }
      ctx.putImageData(imgData, 0, 0);

      var totalPixels = width * height;
      if (inkPixels === 0 || inkPixels / totalPixels < BLANK_PAGE_INK_RATIO) {
        return { isBlank: true, bounds: null };
      }

      // Trim large blank margins on all four sides while preserving a generous
      // quiet zone so edge columns (Date / Balance) are never clipped. This is
      // critical for portrait bank statements centered inside landscape PDF
      // pages where ~50% of the canvas width is empty white margin.
      var pad = CROP_PADDING_PX;
      var bx0 = Math.max(0, minX - pad);
      var bx1 = Math.min(width, maxX + 1 + pad);
      var by0 = Math.max(0, minY - pad);
      var by1 = Math.min(height, maxY + 1 + pad);
      return {
        isBlank: false,
        bounds: { x: bx0, y: by0, w: bx1 - bx0, h: by1 - by0 },
      };
    } catch (_) {
      // Ignore pixel-read restrictions; fall back to raw rendered canvas.
      return { isBlank: false, bounds: null };
    }
  }

  function getOrCreateCanvas(existing) {
    if (existing) return existing;
    return document.createElement('canvas');
  }

  function countDateLikeHits(text) {
    if (!text) return 0;
    var matches = text.match(
      /(?:\b[0-9OoIl|DQZzG]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|DQZzG]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|DQZzG]{2,4}\b|\b[0-9OoIl|]{4}\s*[/.\-|\\]\s*[0-9OoIl|]{1,2}\s*[/.\-|\\]\s*[0-9OoIl|]{1,2}\b|\b[0-9OoIl|]{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\s+[0-9OoIl|]{2,4}\b)/gi
    );
    return matches ? matches.length : 0;
  }

  /**
   * Reconstructs left-to-right table rows from Tesseract word bounding boxes.
   * On wide multi-page scanned bank statements, Tesseract's default `data.text`
   * can split Date / Narration / Amount columns into separate vertical blocks
   * or misalign wrapped cells; Y-band clustering keeps each row intact.
   */
  function reconstructRowsFromWords(data) {
    try {
      var words = data && Array.isArray(data.words) ? data.words : null;
      if (!words || words.length === 0) return '';

      var valid = [];
      var heights = [];
      for (var i = 0; i < words.length; i++) {
        var w = words[i];
        var t = w && w.text ? String(w.text).trim() : '';
        var b = w && w.bbox;
        if (!t || !b) continue;
        var h = b.y1 - b.y0;
        if (h <= 0 || h > 200) continue;
        valid.push({
          text: t,
          x0: b.x0,
          x1: b.x1,
          cy: (b.y0 + b.y1) / 2,
          h: h,
        });
        heights.push(h);
      }
      if (valid.length === 0) return '';

      heights.sort(function (a, b) { return a - b; });
      var medianH = heights[Math.floor(heights.length / 2)] || 14;
      var rowTol = Math.max(6, medianH * 0.55);

      valid.sort(function (a, b) {
        if (Math.abs(a.cy - b.cy) > rowTol) return a.cy - b.cy;
        return a.x0 - b.x0;
      });

      var rows = [];
      for (var j = 0; j < valid.length; j++) {
        var item = valid[j];
        var placed = false;
        for (var r = rows.length - 1; r >= 0 && r >= rows.length - 3; r--) {
          if (Math.abs(item.cy - rows[r].cy) <= rowTol) {
            rows[r].items.push(item);
            rows[r].cy =
              (rows[r].cy * (rows[r].items.length - 1) + item.cy) /
              rows[r].items.length;
            placed = true;
            break;
          }
        }
        if (!placed) {
          rows.push({ cy: item.cy, items: [item] });
        }
      }

      rows.sort(function (a, b) { return a.cy - b.cy; });
      var lines = [];
      for (var k = 0; k < rows.length; k++) {
        var items = rows[k].items;
        items.sort(function (a, b) { return a.x0 - b.x0; });
        var line = items[0].text;
        for (var m = 1; m < items.length; m++) {
          var gap = items[m].x0 - items[m - 1].x1;
          line += (gap > medianH * 1.2 ? '  ' : ' ') + items[m].text;
        }
        lines.push(line);
      }
      return lines.join('\n').trim();
    } catch (_) {
      return '';
    }
  }

  function formatError(err) {
    if (err === null || err === undefined) return String(err);
    if (typeof err === 'string') return err;
    if (err instanceof Error) {
      return (
        (err.name || 'Error') +
        ': ' +
        (err.message || '(no message)') +
        (err.stack ? '\n' + err.stack : '')
      );
    }
    try {
      var name = err.name ? String(err.name) : '';
      var msg = err.message ? String(err.message) : '';
      if (name || msg) {
        return (
          (name || 'Error') +
          ': ' +
          (msg || '(no message)') +
          (err.stack ? '\n' + String(err.stack) : '')
        );
      }
      var json = JSON.stringify(err);
      if (json && json !== '{}') return json;
    } catch (_) {}
    return String(err);
  }

  function logWarn(message) {
    if (window.console && typeof window.console.warn === 'function') {
      window.console.warn(message);
    }
  }

  function canvasToOcrInput(canvas) {
    return new Promise(function (resolve, reject) {
      if (typeof canvas.toBlob === 'function') {
        try {
          canvas.toBlob(function (blob) {
            if (blob && typeof blob.arrayBuffer === 'function') {
              blob.arrayBuffer().then(
                function (buf) {
                  resolve(new Uint8Array(buf));
                },
                function () {
                  try {
                    resolve(canvas.toDataURL('image/png'));
                  } catch (e2) {
                    reject(e2);
                  }
                }
              );
              return;
            }
            if (blob) {
              resolve(blob);
              return;
            }
            try {
              resolve(canvas.toDataURL('image/png'));
            } catch (e) {
              reject(e);
            }
          }, 'image/png');
          return;
        } catch (_) {
          // Fall through to toDataURL.
        }
      }
      try {
        resolve(canvas.toDataURL('image/png'));
      } catch (e) {
        reject(e);
      }
    });
  }

  function toUint8Array(input) {
    if (!input) return null;
    if (input instanceof Uint8Array) return input;
    if (input instanceof ArrayBuffer) return new Uint8Array(input);
    if (ArrayBuffer.isView(input)) {
      return new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
    }
    return null;
  }

  window.MyMoneyPdfOcr = {
    isAvailable: function () {
      try {
        var canvas = document.createElement('canvas');
        return Boolean(
          canvas &&
            typeof canvas.getContext === 'function' &&
            typeof Promise === 'function' &&
            typeof document.createElement === 'function'
        );
      } catch (_) {
        return false;
      }
    },

    getPageCount: async function (pdfBytes) {
      var sessionId = activeSessionId;
      try {
        var bytes = toUint8Array(pdfBytes);
        if (!bytes || bytes.length === 0) return 0;
        await ensureLibraries();
        if (sessionId !== activeSessionId) return 0;
        var doc = await ensurePdfDoc(bytes, sessionId);
        if (!doc || sessionId !== activeSessionId) return 0;
        // Pre-warm the OCR worker so failure (offline/CSP) aborts immediately
        // before entering the per-page OCR loop.
        var worker = await ensureWorker(sessionId);
        if (!worker || sessionId !== activeSessionId) return 0;
        return doc.numPages || 0;
      } catch (err) {
        logWarn('[MyMoneyPdfOcr] getPageCount failed: ' + formatError(err));
        return 0;
      }
    },

    ocrPage: async function (pdfBytes, pageIndex) {
      var sessionId = activeSessionId;
      var stage = 'init';
      var page = null;
      var pageNumber = Math.floor(Number(pageIndex)) + 1;
      try {
        var bytes = toUint8Array(pdfBytes);
        if (!bytes || bytes.length === 0) return '';
        stage = 'load-libraries';
        await ensureLibraries();
        if (sessionId !== activeSessionId) return '';
        stage = 'open-pdf';
        var doc = await ensurePdfDoc(bytes, sessionId);
        if (!doc || sessionId !== activeSessionId) return '';
        if (!pageNumber || pageNumber < 1 || pageNumber > doc.numPages) return '';

        stage = 'get-page';
        page = await doc.getPage(pageNumber);
        if (sessionId !== activeSessionId) return '';

        stage = 'get-viewport';
        var baseViewport = page.getViewport({ scale: 1.0 });
        var isLandscape = baseViewport.width > baseViewport.height;
        var scale = isLandscape ? LANDSCAPE_RENDER_SCALE : RENDER_SCALE;
        if (baseViewport.width * scale > MAX_RENDER_WIDTH_PX) {
          scale = MAX_RENDER_WIDTH_PX / baseViewport.width;
        }
        if (baseViewport.height * scale > MAX_RENDER_HEIGHT_PX) {
          scale = Math.min(scale, MAX_RENDER_HEIGHT_PX / baseViewport.height);
        }
        if (scale < 0.75) scale = 0.75;
        var viewport = page.getViewport({ scale: scale });

        // Reuse a single offscreen canvas across pages to avoid DOM thrashing.
        stage = 'create-canvas';
        activeCanvas = getOrCreateCanvas(activeCanvas);
        var canvas = activeCanvas;
        var renderW = Math.max(1, Math.floor(viewport.width));
        var renderH = Math.max(1, Math.floor(viewport.height));
        if (canvas.width !== renderW) canvas.width = renderW;
        if (canvas.height !== renderH) canvas.height = renderH;
        var ctx = canvas.getContext('2d', {
          alpha: false,
          willReadFrequently: true,
        });
        if (!ctx) return '';

        // Reset any stale transform matrix before painting.
        if (typeof ctx.setTransform === 'function') {
          ctx.setTransform(1, 0, 0, 1, 0, 0);
        }
        // Fill white background so transparent PDFs render crisply for OCR.
        ctx.fillStyle = '#FFFFFF';
        ctx.fillRect(0, 0, renderW, renderH);

        stage = 'render-page';
        await page.render({ canvasContext: ctx, viewport: viewport }).promise;
        if (sessionId !== activeSessionId) return '';

        stage = 'preprocess-canvas';
        var measure = preprocessAndMeasureCanvas(canvas, ctx);
        if (measure.isBlank) {
          return '';
        }
        if (sessionId !== activeSessionId) return '';

        // Trim large blank margins on all sides while keeping a white quiet zone
        // so edge columns are never clipped. Checking total area savings handles
        // both vertical whitespace and portrait scans centered on landscape pages.
        stage = 'crop-canvas';
        var ocrTarget = canvas;
        var b = measure.bounds;
        if (
          b &&
          b.w > 0 &&
          b.h > 0 &&
          b.w * b.h < renderW * renderH * (1 - MIN_CROP_SAVINGS_RATIO)
        ) {
          activeCropCanvas = getOrCreateCanvas(activeCropCanvas);
          if (activeCropCanvas.width !== b.w) activeCropCanvas.width = b.w;
          if (activeCropCanvas.height !== b.h) activeCropCanvas.height = b.h;
          var cropCtx = activeCropCanvas.getContext('2d', { alpha: false });
          if (cropCtx) {
            if (typeof cropCtx.setTransform === 'function') {
              cropCtx.setTransform(1, 0, 0, 1, 0, 0);
            }
            cropCtx.fillStyle = '#FFFFFF';
            cropCtx.fillRect(0, 0, b.w, b.h);
            cropCtx.drawImage(canvas, b.x, b.y, b.w, b.h, 0, 0, b.w, b.h);
            ocrTarget = activeCropCanvas;
          }
        }

        stage = 'encode-image';
        var ocrInput = await canvasToOcrInput(ocrTarget);
        if (sessionId !== activeSessionId) return '';

        stage = 'ensure-worker';
        var worker = await ensureWorker(sessionId);
        if (!worker || sessionId !== activeSessionId) return '';
        stage = 'recognize-primary';
        var result = await worker.recognize(ocrInput);
        if (sessionId !== activeSessionId) return '';
        var rawText = result && result.data && result.data.text ? String(result.data.text).trim() : '';
        var bboxText = result && result.data ? reconstructRowsFromWords(result.data) : '';
        var rawDates = countDateLikeHits(rawText);
        var bboxDates = countDateLikeHits(bboxText);
        var text =
          bboxText &&
          (bboxDates > rawDates ||
            (bboxDates === rawDates && bboxText.length >= rawText.length * 0.85))
            ? bboxText
            : rawText;

        // If PSM 6 produced empty text or very few date-like hits (common on
        // multi-column scanned statements with logos, wide gutters, or noisy
        // decimal glyphs), retry once with PSM 4 (single column of variable-
        // size text). Do NOT gate on amount hits, because noisy OCR can drop
        // decimals on the same pass it drops date slashes.
        var primaryDates = countDateLikeHits(text);
        var shouldRetryPsm4 =
          !text || (primaryDates < 3 && text.length < 2500);
        if (shouldRetryPsm4) {
          stage = 'recognize-psm4';
          try {
            await worker.setParameters({
              tessedit_pageseg_mode: '4',
              preserve_interword_spaces: '1',
            });
            if (sessionId !== activeSessionId) return '';
            var altResult = await worker.recognize(ocrInput);
            if (sessionId !== activeSessionId) return '';
            var altRaw =
                altResult && altResult.data && altResult.data.text
                    ? String(altResult.data.text).trim()
                    : '';
            var altBbox = altResult && altResult.data ? reconstructRowsFromWords(altResult.data) : '';
            var altRawDates = countDateLikeHits(altRaw);
            var altBboxDates = countDateLikeHits(altBbox);
            var altText =
              altBbox &&
              (altBboxDates > altRawDates ||
                (altBboxDates === altRawDates && altBbox.length >= altRaw.length * 0.85))
                ? altBbox
                : altRaw;
            var altDates = countDateLikeHits(altText);
            if (
              altDates > primaryDates ||
              (altDates === primaryDates && altText.length > text.length)
            ) {
              text = altText;
            }
          } catch (_) {
            // Keep primary result if fallback PSM fails.
          } finally {
            if (sessionId === activeSessionId) {
              try {
                await worker.setParameters({
                  tessedit_pageseg_mode: '6',
                  preserve_interword_spaces: '1',
                });
              } catch (_) {}
            }
          }
        }
        return text;
      } catch (err) {
        logWarn(
          '[MyMoneyPdfOcr] ocrPage failed (page=' +
            pageNumber +
            ', stage=' +
            stage +
            '): ' +
            formatError(err)
        );
        if (stage === 'recognize-primary' && activeWorker) {
          var brokenWorker = activeWorker;
          activeWorker = null;
          try {
            await brokenWorker.terminate();
          } catch (_) {}
        }
        return '';
      } finally {
        if (page && typeof page.cleanup === 'function') {
          try {
            page.cleanup();
          } catch (_) {}
        }
      }
    },

    dispose: async function () {
      activeSessionId += 1;
      var doc = activePdfDoc;
      var worker = activeWorker;
      var c1 = activeCanvas;
      var c2 = activeCropCanvas;
      activePdfDoc = null;
      activePdfFingerprint = null;
      activeWorker = null;
      activeCanvas = null;
      activeCropCanvas = null;
      if (c1) {
        c1.width = 0;
        c1.height = 0;
      }
      if (c2) {
        c2.width = 0;
        c2.height = 0;
      }
      if (doc) {
        try {
          await doc.destroy();
        } catch (_) {}
      }
      if (worker) {
        try {
          await worker.terminate();
        } catch (_) {}
      }
    },
  };
})();
