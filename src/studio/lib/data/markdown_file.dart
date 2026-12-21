import 'dart:convert';

import 'package:file_picker/file_picker.dart';

/// 让用户挑一个 Markdown 文本文件并读出来。
///
/// 用户取消返回 null；读文件出错抛出原始异常，由调用方转成提示。
Future<String?> pickMarkdownText() async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['md', 'markdown', 'txt'],
  );
  if (files.isEmpty) {
    return null;
  }
  return utf8.decode(await files.single.readAsBytes(), allowMalformed: true);
}
