import 'dart:convert';
import 'dart:typed_data';

import 'image_compressor_models.dart';

Future<CompressedImageResult> compressReceiptImage({
  required Uint8List bytes,
  required String originalMime,
  int maxBytes = kTargetMaxReceiptBytes,
  int maxDimension = kMaxReceiptDimensionPx,
}) async {
  return CompressedImageResult(
    base64Data: base64Encode(bytes),
    mimeType: originalMime,
    originalBytes: bytes.length,
    compressedBytes: bytes.length,
    wasCompressed: false,
  );
}
