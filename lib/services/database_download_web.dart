import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<void> baixarArquivoBanco(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/vnd.sqlite3',
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  try {
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = filename;
    link.click();
  } finally {
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 1),
        () => web.URL.revokeObjectURL(url),
      ),
    );
  }
}
