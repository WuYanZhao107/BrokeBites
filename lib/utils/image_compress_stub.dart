import 'dart:typed_data';

/// 非网页平台：暂不压缩（以后打包 App 时可以换成原生压缩插件）。
Future<({Uint8List bytes, String mimeType})> compressImage(
  Uint8List bytes,
  String mimeType, {
  required int maxSide,
  required double quality,
}) async =>
    (bytes: bytes, mimeType: mimeType);
