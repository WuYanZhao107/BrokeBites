import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// 网页端：createImageBitmap 解码 → canvas 缩放 → 导出 JPEG。
Future<({Uint8List bytes, String mimeType})> compressImage(
  Uint8List bytes,
  String mimeType, {
  required int maxSide,
  required double quality,
}) async {
  final original = (bytes: bytes, mimeType: mimeType);
  try {
    final source = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final bitmap = await web.window.createImageBitmap(source).toDart;
    final longest = math.max(bitmap.width, bitmap.height);
    final scale = longest > maxSide ? maxSide / longest : 1.0;
    final width = math.max(1, (bitmap.width * scale).round());
    final height = math.max(1, (bitmap.height * scale).round());

    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    final context = canvas.getContext('2d')! as web.CanvasRenderingContext2D;
    // JPEG 没有透明通道，先铺白底，避免透明 PNG 变成黑底
    context.fillStyle = 'white'.toJS;
    context.fillRect(0, 0, width, height);
    context.drawImage(bitmap, 0, 0, width, height);
    bitmap.close();

    final completer = Completer<web.Blob?>();
    void onBlob(web.Blob? blob) => completer.complete(blob);
    canvas.toBlob(onBlob.toJS, 'image/jpeg', quality.toJS);
    final blob = await completer.future;
    if (blob == null) return original;

    final buffer = await blob.arrayBuffer().toDart;
    final compressed = buffer.toDart.asUint8List();
    return compressed.length < bytes.length
        ? (bytes: compressed, mimeType: 'image/jpeg')
        : original;
  } catch (_) {
    return original;
  }
}
