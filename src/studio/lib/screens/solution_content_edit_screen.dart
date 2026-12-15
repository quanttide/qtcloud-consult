import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 正文全文编辑页：正文独占整屏，键盘抬起时也不被压扁；支持粘贴替换、
/// 从 .md 文件导入与清空，退出前有未保存提醒。
class SolutionContentEditScreen extends StatefulWidget {
  /// 构造正文编辑页。
  const SolutionContentEditScreen({super.key, required this.initialText});

  /// 打开时的正文。
  final String initialText;

  @override
  State<SolutionContentEditScreen> createState() =>
      _SolutionContentEditScreenState();
}

class _SolutionContentEditScreenState extends State<SolutionContentEditScreen> {
  late final TextEditingController _controller;
  bool _approvedLeave = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    // 正文变了要重建一次：PopScope 的 canPop 跟着刷新。
    _controller.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _dirty => _controller.text != widget.initialText;

  Future<void> _pasteReplace() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted) {
      return;
    }
    if (text == null || text.trim().isEmpty) {
      _snack('剪贴板里没有文本');
      return;
    }
    final confirmed = await _confirmReplace(text);
    if (confirmed) {
      _controller.text = text;
    }
  }

  Future<void> _importFile() async {
    List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['md', 'markdown', 'txt'],
      );
    } catch (error) {
      if (mounted) {
        _snack('读取文件失败：$error');
      }
      return;
    }
    if (!mounted) {
      return;
    }
    if (files.isEmpty) {
      return;
    }
    final text = utf8.decode(
      await files.single.readAsBytes(),
      allowMalformed: true,
    );
    if (!mounted) {
      return;
    }
    final confirmed = await _confirmReplace(text);
    if (confirmed) {
      _controller.text = text;
    }
  }

  Future<void> _clear() async {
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
    if (confirmed == true) {
      _controller.clear();
    }
  }

  Future<bool> _confirmReplace(String text) async {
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

  Future<void> _confirmDiscard() async {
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
    if (discard == true && mounted) {
      setState(() => _approvedLeave = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_dirty || _approvedLeave,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _confirmDiscard();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('编辑正文'),
          actions: [
            PopupMenuButton<String>(
              tooltip: '正文操作',
              onSelected: (value) {
                switch (value) {
                  case 'paste':
                    _pasteReplace();
                  case 'import':
                    _importFile();
                  case 'clear':
                    _clear();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'paste', child: Text('粘贴替换正文')),
                PopupMenuItem(value: 'import', child: Text('从文件导入 .md')),
                PopupMenuItem(value: 'clear', child: Text('清空正文')),
              ],
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(_controller.text),
              child: const Text('完成'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    key: const Key('solution-content-editor'),
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    autofocus: false,
                    decoration: const InputDecoration(
                      hintText: 'Markdown 正文',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      '粘贴替换或导入会整篇覆盖当前正文',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _controller,
                      builder: (context, value, _) =>
                          Text('共 ${value.text.length} 字'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
