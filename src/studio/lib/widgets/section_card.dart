import 'package:flutter/material.dart';

import '../ui/studio_theme.dart';

/// 详情与编辑共用的分区卡片：白底描边圆角卡，标题在卡内顶部。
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
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: StudioColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: StudioColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: child),
          ],
        ),
      ),
    );
  }
}
