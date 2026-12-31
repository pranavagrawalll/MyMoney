import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'web_pdf_ocr_bridge.dart';

@JS('window')
external JSObject get _window;

class _BrowserWebPdfOcrBridge implements WebPdfOcrBridge {
  static const Duration _prepareTimeout = Duration(seconds: 60);
  static const Duration _pageOcrTimeout = Duration(seconds: 60);

  JSObject? get _helper {
    try {
      final obj = _window.getProperty<JSAny?>('MyMoneyPdfOcr'.toJS);
      if (obj == null || !obj.isA<JSObject>()) return null;
      return obj as JSObject;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> isSupported() async {
    final helper = _helper;
    if (helper == null) return false;
    try {
      final res = helper.callMethod<JSAny?>('isAvailable'.toJS);
      if (res != null && res.isA<JSBoolean>()) {
        return (res as JSBoolean).toDart;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int?> getPdfPageCount(Uint8List pdfBytes) async {
    final helper = _helper;
    if (helper == null || pdfBytes.isEmpty) return null;
    try {
      final promise = helper.callMethod<JSPromise<JSAny?>>(
        'getPageCount'.toJS,
        pdfBytes.toJS,
      );
      final result = await promise.toDart.timeout(_prepareTimeout);
      if (result != null && result.isA<JSNumber>()) {
        final count = (result as JSNumber).toDartInt;
        return count > 0 ? count : null;
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[MyMoneyPdfOcrBridge] getPdfPageCount failed: $e');
      }
      return null;
    }
  }

  @override
  Future<String?> ocrPdfPage(Uint8List pdfBytes, int pageIndex) async {
    final helper = _helper;
    if (helper == null || pdfBytes.isEmpty || pageIndex < 0) return null;
    try {
      final promise = helper.callMethod<JSPromise<JSAny?>>(
        'ocrPage'.toJS,
        pdfBytes.toJS,
        pageIndex.toJS,
      );
      final result = await promise.toDart.timeout(_pageOcrTimeout);
      if (result != null && result.isA<JSString>()) {
        final text = (result as JSString).toDart.trim();
        return text.isEmpty ? null : text;
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[MyMoneyPdfOcrBridge] ocrPdfPage($pageIndex) failed: $e',
        );
      }
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    final helper = _helper;
    if (helper == null) return;
    try {
      final promise = helper.callMethod<JSPromise<JSAny?>>('dispose'.toJS);
      await promise.toDart.timeout(const Duration(seconds: 5));
    } catch (_) {
      // Ignore cleanup timeouts/errors.
    }
  }
}

WebPdfOcrBridge createWebPdfOcrBridgeImpl() => _BrowserWebPdfOcrBridge();
