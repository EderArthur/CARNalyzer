import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'database_download.dart';

/// Salva [bytes] como arquivo para o usuário.
///
/// Na Web inicia o download pelo navegador; nas demais plataformas abre a
/// janela nativa "Salvar como". Retorna `false` se o usuário cancelar.
Future<bool> salvarArquivo(
  Uint8List bytes,
  String nomeArquivo,
  String mimeType,
) async {
  if (kIsWeb) {
    await baixarArquivoBanco(bytes, nomeArquivo, mimeType: mimeType);
    return true;
  }
  final uri = await FilePicker.saveFile(
    fileName: nomeArquivo,
    bytes: bytes,
    mimeType: mimeType,
    dialogTitle: 'Salvar $nomeArquivo',
  );
  return uri != null;
}
