import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

Future<String> exportPdfBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  Directory targetDir;
  try {
    final downloadDir = Directory('/storage/emulated/0/Download');
    if (await downloadDir.exists()) {
      targetDir = downloadDir;
    } else {
      targetDir = (await getExternalStorageDirectory()) ?? await getApplicationDocumentsDirectory();
    }
  } catch (_) {
    targetDir = await getApplicationDocumentsDirectory();
  }

  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }
  final outFile = File('${targetDir.path}/$fileName');
  await outFile.writeAsBytes(bytes, flush: true);
  return outFile.path;
}