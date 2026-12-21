import 'package:flutter/material.dart';

/// 编辑表单的正文区：只给预览与「编辑正文」入口，正文本身进整屏页改。
class SolutionContentSection extends StatelessWidget {
  /// 构造正文区。
  const SolutionContentSection({
    super.key,
    required this.content,
    required this.onEdit,
  });

  /// 正文输入。
  final TextEditingController content;

  /// 进整屏编辑页。
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: content,
          builder: (context, value, _) {
            final text = value.text;
            if (text.trim().isEmpty) {
              return Text(
                '正文为空。',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              );
            }
            return Text(
              text,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            );
          },
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: content,
          builder: (context, value, _) => OutlinedButton.icon(
            key: const Key('solution-content-edit-button'),
            onPressed: onEdit,
            icon: const Icon(Icons.edit_note_outlined),
            label: Text('编辑正文（共 ${value.text.length} 字）'),
          ),
        ),
      ],
    );
  }
}
