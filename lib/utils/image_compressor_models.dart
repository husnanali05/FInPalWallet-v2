const int kTargetMaxReceiptBytes = 150 * 1024;
const int kMaxReceiptDimensionPx = 1024;

class CompressedImageResult {
  final String base64Data;
  final String mimeType;
  final int originalBytes;
  final int compressedBytes;
  final bool wasCompressed;

  const CompressedImageResult({
    required this.base64Data,
    required this.mimeType,
    required this.originalBytes,
    required this.compressedBytes,
    required this.wasCompressed,
  });

  String get dataUrl => 'data:$mimeType;base64,$base64Data';

  String get sizeSummaryLabel {
    final after = _formatBytes(compressedBytes);
    if (!wasCompressed || compressedBytes >= originalBytes) {
      return after;
    }
    return '${_formatBytes(originalBytes)} → $after';
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    final kb = (bytes / 1024).ceil();
    return '${kb < 1 ? 1 : kb} KB';
  }
}
