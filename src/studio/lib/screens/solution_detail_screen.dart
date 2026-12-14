import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import 'solution_edit_screen.dart';

/// 方案详情：标识、摘要与 Markdown 正文，可进编辑表单。
class SolutionDetailScreen extends StatefulWidget {
  /// 构造详情页。
  const SolutionDetailScreen({
    super.key,
    required this.solution,
    required this.repository,
  });

  /// 要展示的方案。
  final Solution solution;

  /// 方案仓储 Port。
  final SolutionRepository repository;

  @override
  State<SolutionDetailScreen> createState() => _SolutionDetailScreenState();
}

class _SolutionDetailScreenState extends State<SolutionDetailScreen> {
  late Solution _solution;

  @override
  void initState() {
    super.initState();
    _solution = widget.solution;
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Solution>(
      MaterialPageRoute<Solution>(
        builder: (_) => SolutionEditScreen(
          solution: _solution,
          repository: widget.repository,
        ),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    setState(() => _solution = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已保存')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final solution = _solution;
    return Scaffold(
      appBar: AppBar(
        title: Text(solution.title),
        actions: [
          IconButton(
            onPressed: _edit,
            tooltip: '编辑方案',
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text(solution.name)),
                  if (solution.isChild)
                    Chip(label: Text('子方案 · ${solution.parent}')),
                ],
              ),
              if (solution.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(solution.description, style: theme.textTheme.titleMedium),
              ],
              const Divider(height: 32),
              if (solution.content.isEmpty)
                Text(
                  '正文为空。',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                MarkdownBody(
                  data: solution.content,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                    p: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
                    h1: theme.textTheme.headlineMedium,
                    h2: theme.textTheme.titleLarge,
                    h3: theme.textTheme.titleMedium,
                    blockquoteDecoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
