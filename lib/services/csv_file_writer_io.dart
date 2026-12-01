import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Guarda el archivo CSV en el directorio de documentos del dispositivo (Android/Windows).
Future<String?> saveCsvFileToPlatform(
  String fileName,
  String csvContent, {
  String? customDirectoryPath,
}) async {
  final dirPath =
      customDirectoryPath ?? (await getApplicationDocumentsDirectory()).path;
  final filePath = p.join(dirPath, fileName);
  final file = File(filePath);
  await file.writeAsString(csvContent, flush: true);
  return file.path;
}
