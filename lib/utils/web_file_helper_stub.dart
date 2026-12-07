bool get supportsDirectJsonFileTransfer => false;

bool downloadJsonFile(String fileName, String content) => false;

bool downloadBinaryFile(
  String fileName,
  List<int> bytes, {
  String mimeType = 'image/png',
}) =>
    false;

Future<String?> pickJsonFileContent() async => null;
