import 'package:flutter/material.dart';

/// 详情与编辑共用的分区卡片：标题在上，内容包在带描边的卡片里。
class SectionCard extends StatelessWidget {
  /// 构造分区卡片。
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  /// 分区标题。
  final String title;

  /// 分区内容。
  final Widget child;

  /// 标题行右侧的操作入口（如复制正文）。
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ],
    );
  }
}
