import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:js' as js;

bool get supportsDirectJsonFileTransfer => true;

bool _triggerBlobDownload(String fileName, List<int> bytes, String mimeType) {
  try {
    final b64Content = base64Encode(bytes);
    final b64Name = base64Encode(utf8.encode(fileName));
    final b64Mime = base64Encode(utf8.encode(mimeType));
    js.context.callMethod('eval', [
      '''
      (function() {
        var bin = atob('$b64Content');
        var bytes = new Uint8Array(bin.length);
        for (var i = 0; i < bin.length; i++) {
          bytes[i] = bin.charCodeAt(i);
        }
        var name = atob('$b64Name');
        var mime = atob('$b64Mime');
        var blob = new Blob([bytes], {type: mime});
        var url = window.URL.createObjectURL(blob);
        var a = document.createElement('a');
        a.href = url;
        a.download = name;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        window.URL.revokeObjectURL(url);
      })();
      '''
    ]);
    return true;
  } catch (_) {
    return false;
  }
}

bool downloadJsonFile(String fileName, String content) {
  return _triggerBlobDownload(
    fileName,
    utf8.encode(content),
    'application/json;charset=utf-8;',
  );
}

bool downloadBinaryFile(
  String fileName,
  List<int> bytes, {
  String mimeType = 'image/png',
}) {
  return _triggerBlobDownload(fileName, bytes, mimeType);
}

Future<String?> pickJsonFileContent() {
  final completer = Completer<String?>();
  final cbName = '__finpalPickJson_${DateTime.now().microsecondsSinceEpoch}';

  void cleanup() {
    js.context.deleteProperty(cbName);
  }

  js.context[cbName] = (dynamic result) {
    cleanup();
    if (!completer.isCompleted) {
      completer.complete(result is String ? result : null);
    }
  };

  try {
    js.context.callMethod('eval', [
      '''
      (function() {
        var input = document.createElement('input');
        input.type = 'file';
        input.accept = '.json,application/json';
        input.style.display = 'none';
        var resolved = false;
        function done(val) {
          if (resolved) return;
          resolved = true;
          if (input.parentNode) input.parentNode.removeChild(input);
          if (window['$cbName']) window['$cbName'](val);
        }
        input.onchange = function(e) {
          var file = e.target && e.target.files && e.target.files[0];
          if (!file) { done(null); return; }
          var reader = new FileReader();
          reader.onload = function(ev) { done(ev.target ? ev.target.result : null); };
          reader.onerror = function() { done(null); };
          reader.readAsText(file, 'UTF-8');
        };
        window.addEventListener('focus', function onFocus() {
          window.removeEventListener('focus', onFocus);
          setTimeout(function() {
            if (!resolved && (!input.files || input.files.length === 0)) {
              done(null);
            }
          }, 500);
        });
        document.body.appendChild(input);
        input.click();
      })();
      '''
    ]);
  } catch (_) {
    cleanup();
    if (!completer.isCompleted) completer.complete(null);
  }

  return completer.future;
}
