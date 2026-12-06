import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:js' as js;
import 'dart:typed_data';

import 'image_compressor_models.dart';

Future<CompressedImageResult> compressReceiptImage({
  required Uint8List bytes,
  required String originalMime,
  int maxBytes = kTargetMaxReceiptBytes,
  int maxDimension = kMaxReceiptDimensionPx,
}) async {
  final rawBase64 = base64Encode(bytes);
  if (bytes.length <= maxBytes && originalMime == 'image/jpeg') {
    return CompressedImageResult(
      base64Data: rawBase64,
      mimeType: originalMime,
      originalBytes: bytes.length,
      compressedBytes: bytes.length,
      wasCompressed: false,
    );
  }

  final completer = Completer<CompressedImageResult>();
  final cbName = '__finpalCompressImg_${DateTime.now().microsecondsSinceEpoch}';

  void cleanup() {
    js.context.deleteProperty(cbName);
  }

  js.context[cbName] = (dynamic resultBase64) {
    cleanup();
    if (!completer.isCompleted) {
      if (resultBase64 is String && resultBase64.isNotEmpty) {
        try {
          final compressedBytes = base64Decode(resultBase64).length;
          if (compressedBytes > 0 && compressedBytes < bytes.length) {
            completer.complete(
              CompressedImageResult(
                base64Data: resultBase64,
                mimeType: 'image/jpeg',
                originalBytes: bytes.length,
                compressedBytes: compressedBytes,
                wasCompressed: true,
              ),
            );
            return;
          }
        } catch (_) {}
      }
      completer.complete(
        CompressedImageResult(
          base64Data: rawBase64,
          mimeType: originalMime,
          originalBytes: bytes.length,
          compressedBytes: bytes.length,
          wasCompressed: false,
        ),
      );
    }
  };

  try {
    final safeMime = originalMime.replaceAll("'", '');
    js.context.callMethod('eval', [
      '''
      (function() {
        var doneCalled = false;
        function finish(val) {
          if (doneCalled) return;
          doneCalled = true;
          if (window['$cbName']) window['$cbName'](val);
        }
        try {
          var img = new Image();
          img.onload = function() {
            try {
              var w = img.naturalWidth || img.width;
              var h = img.naturalHeight || img.height;
              var maxDim = $maxDimension;
              if (w > maxDim || h > maxDim) {
                if (w >= h) {
                  h = Math.round(h * maxDim / w);
                  w = maxDim;
                } else {
                  w = Math.round(w * maxDim / h);
                  h = maxDim;
                }
              }
              var canvas = document.createElement('canvas');
              canvas.width = Math.max(1, w);
              canvas.height = Math.max(1, h);
              var ctx = canvas.getContext('2d');
              ctx.fillStyle = '#FFFFFF';
              ctx.fillRect(0, 0, canvas.width, canvas.height);
              ctx.drawImage(img, 0, 0, canvas.width, canvas.height);

              var qualities = [0.78, 0.64, 0.50, 0.38];
              var bestB64 = '';
              for (var i = 0; i < qualities.length; i++) {
                var dataUrl = canvas.toDataURL('image/jpeg', qualities[i]);
                var b64 = dataUrl.split(',')[1] || '';
                bestB64 = b64;
                var approxBytes = Math.floor(b64.length * 0.75);
                if (approxBytes <= $maxBytes) {
                  break;
                }
              }
              finish(bestB64);
            } catch (err) {
              finish(null);
            }
          };
          img.onerror = function() { finish(null); };
          img.src = 'data:$safeMime;base64,$rawBase64';
        } catch (err) {
          finish(null);
        }
      })();
      '''
    ]);
  } catch (_) {
    cleanup();
    if (!completer.isCompleted) {
      completer.complete(
        CompressedImageResult(
          base64Data: rawBase64,
          mimeType: originalMime,
          originalBytes: bytes.length,
          compressedBytes: bytes.length,
          wasCompressed: false,
        ),
      );
    }
  }

  return completer.future;
}
