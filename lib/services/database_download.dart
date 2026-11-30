import 'dart:typed_data';

import 'database_download_stub.dart'
    if (dart.library.js_interop) 'database_download_web.dart'
    as platform;

Future<void> baixarArquivoBanco(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/vnd.sqlite3',
}) => platform.baixarArquivoBanco(bytes, filename, mimeType: mimeType);
