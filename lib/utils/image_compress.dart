import 'dart:typed_data';

import 'image_compress_stub.dart'
    if (dart.library.js_interop) 'image_compress_web.dart' as impl;

/// 压缩后的图片。
typedef CompressedImage = ({Uint8List bytes, String mimeType});

/// 把照片缩到最长边 [maxSide] 像素，并转成 JPEG。
///
/// 网页端用浏览器的 canvas 处理（GPU 加速，几十毫秒一张），
/// 手机截图这类 PNG 也会转成 JPEG，体积通常能从几 MB 降到几百 KB。
/// 浏览器解不开（比如 Windows 上的 HEIC）或压缩后反而更大时，原样返回。
Future<CompressedImage> compressImage(
  Uint8List bytes,
  String mimeType, {
  int maxSide = 1200,
  double quality = 0.75,
}) =>
    impl.compressImage(bytes, mimeType, maxSide: maxSide, quality: quality);
