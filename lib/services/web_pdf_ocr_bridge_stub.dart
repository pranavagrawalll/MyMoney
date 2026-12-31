import 'dart:typed_data';

import 'web_pdf_ocr_bridge.dart';

class _StubWebPdfOcrBridge implements WebPdfOcrBridge {
  @override
  Future<bool> isSupported() async => false;

  @override
  Future<int?> getPdfPageCount(Uint8List pdfBytes) async => null;

  @override
  Future<String?> ocrPdfPage(Uint8List pdfBytes, int pageIndex) async => null;

  @override
  Future<void> dispose() async {}
}

WebPdfOcrBridge createWebPdfOcrBridgeImpl() => _StubWebPdfOcrBridge();
