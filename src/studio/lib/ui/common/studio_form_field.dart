import 'package:flutter/material.dart';

import '../studio_theme.dart';

/// 表单字段：标签固定放在输入框上方，对齐原型里的 label + input 排法。
class StudioFormField extends StatelessWidget {
  const StudioFormField({super.key, required this.label, required this.child});

  /// 框上方的字段名。
  final String label;

  /// 输入控件本身（保留各自的 key 与校验）。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: StudioColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
