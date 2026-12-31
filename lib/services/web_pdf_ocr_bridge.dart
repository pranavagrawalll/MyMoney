import 'dart:typed_data';

import 'web_pdf_ocr_bridge_stub.dart'
    if (dart.library.js_interop) 'web_pdf_ocr_bridge_web.dart';

/// Platform-agnostic bridge for browser-side scanned PDF rendering (`pdf.js`)
/// and OCR (`tesseract.js`) on Flutter Web. On native platforms and VM tests
/// this returns unsupported safely without pulling in any web-only libraries.
abstract class WebPdfOcrBridge {
  Future<bool> isSupported();

  /// Prepares browser PDF/OCR libraries, opens [pdfBytes], and returns the
  /// total page count, or `null` if unavailable/offline/blocked/invalid.
  Future<int?> getPdfPageCount(Uint8List pdfBytes);

  /// Renders [pageIndex] (0-based) to an offscreen canvas and runs OCR,
  /// returning extracted text or `null` if unavailable or empty.
  Future<String?> ocrPdfPage(Uint8List pdfBytes, int pageIndex);

  /// Releases the cached PDF document and terminates the OCR worker.
  Future<void> dispose();
}

WebPdfOcrBridge createDefaultWebPdfOcrBridge() => createWebPdfOcrBridgeImpl();
