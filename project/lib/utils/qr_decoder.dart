import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Giải mã QR từ một file ảnh (thuần Dart → chạy được trên Windows/desktop
/// lẫn Android/iOS, không cần camera). Trả về nội dung QR, hoặc null nếu
/// không đọc được / ảnh không chứa QR.
String? decodeQrFromImage(String imagePath) {
  final Uint8List bytes;
  try {
    bytes = File(imagePath).readAsBytesSync();
  } catch (_) {
    return null;
  }

  final image = img.decodeImage(bytes);
  if (image == null) return null;

  final source = RGBLuminanceSource(
    image.width,
    image.height,
    image
        .convert(numChannels: 4)
        .getBytes(order: img.ChannelOrder.abgr)
        .buffer
        .asInt32List(),
  );

  final reader = QRCodeReader();
  // Thử 2 kiểu nhị phân hoá: Hybrid hợp ảnh chụp màn hình có nền phức tạp,
  // GlobalHistogram hợp ảnh QR nền trắng đơn giản.
  for (final binarizer in [
    BinaryBitmap(HybridBinarizer(source)),
    BinaryBitmap(GlobalHistogramBinarizer(source)),
  ]) {
    try {
      return reader.decode(binarizer).text;
    } catch (_) {
      // thử kiểu tiếp theo
    }
  }
  return null;
}

/// Tách **mã nhóm** từ nội dung QR. Chấp nhận cả link `quynhom://join/<code>`
/// lẫn mã trần.
String extractInviteCode(String raw) {
  final s = raw.trim();
  const prefix = 'quynhom://join/';
  if (s.toLowerCase().startsWith(prefix)) return s.substring(prefix.length);
  final uri = Uri.tryParse(s);
  if (uri != null && uri.scheme == 'quynhom' && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.last;
  }
  return s;
}
