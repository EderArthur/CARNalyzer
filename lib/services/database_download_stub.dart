import 'dart:typed_data';

Future<void> baixarArquivoBanco(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/vnd.sqlite3',
}) =>
    throw UnsupportedError('O download do banco está disponível na Web.');
