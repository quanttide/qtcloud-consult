import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

/// 方案详情：标识、摘要与 Markdown 正文，正文可选中复制。
class SolutionDetailScreen extends StatelessWidget {
  /// 构造详情页。
  const SolutionDetailScreen({super.key, required this.solution});

  /// 要展示的方案。
  final Solution solution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parent = solution.parent;
    final isChild = parent != null && parent.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(solution.title)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(solution.name)),
              if (isChild) Chip(label: Text('子方案 · $parent')),
            ],
          ),
          if (solution.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(solution.description, style: theme.textTheme.titleMedium),
          ],
          const Divider(height: 32),
          SelectableText(
            solution.content.isEmpty ? '正文为空。' : solution.content,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
          ),
        ],
      ),
    );
  }
}
