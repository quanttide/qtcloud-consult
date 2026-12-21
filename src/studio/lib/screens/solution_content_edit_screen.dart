import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/markdown_file.dart';
import '../ui/solutions/content_edit_dialogs.dart';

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
    if (await confirmReplaceContent(context, text) && mounted) {
      _controller.text = text;
    }
  }

  Future<void> _importFile() async {
    String? text;
    try {
      text = await pickMarkdownText();
    } catch (error) {
      if (mounted) {
        _snack('读取文件失败：$error');
      }
      return;
    }
    if (!mounted || text == null) {
      return;
    }
    if (await confirmReplaceContent(context, text) && mounted) {
      _controller.text = text;
    }
  }

  Future<void> _clear() async {
    if (await confirmClearContent(context) && mounted) {
      _controller.clear();
    }
  }

  Future<void> _confirmDiscard() async {
    if (await confirmDiscardContent(context) && mounted) {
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
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_controller.text),
                child: const Text('完成'),
              ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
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
