import 'package:flutter/material.dart';

/// 替换整篇正文前的预览确认。
Future<bool> confirmReplaceContent(BuildContext context, String text) async {
  final preview = text.length > 300 ? '${text.substring(0, 300)}…' : text;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('替换整篇正文'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('共 ${text.length} 字，开头如下：'),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: SingleChildScrollView(child: Text(preview)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('替换正文'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// 清空正文前的确认。
Future<bool> confirmClearContent(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('清空正文'),
      content: const Text('清空后可以重新粘贴或输入，保存前不会影响线上内容。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('清空'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// 正文改过未保存、要退出时的确认。
Future<bool> confirmDiscardContent(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('放弃未保存的修改？'),
      content: const Text('正文改过还没点「完成」，返回将丢掉这些改动。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('继续编辑'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('放弃'),
        ),
      ],
    ),
  );
  return discard == true;
}
