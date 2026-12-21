import 'package:flutter/material.dart';

import '../studio_theme.dart';

/// 弹窗统一走这里：原型同款圆角、浅底与遮罩色。
Future<T?> showStudioDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: StudioColors.scrim,
    builder: builder,
  );
}

/// 原型风格弹窗：标题行带关闭、内容可滚动、底部右侧动作区。
class StudioDialog extends StatelessWidget {
  const StudioDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  /// 弹窗标题。
  final String title;

  /// 弹窗正文或表单。
  final Widget content;

  /// 底部动作按钮，按从左到右排列且右对齐。
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: StudioColors.dialog,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('studio-dialog-close'),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: '关闭',
                    icon: const Icon(Icons.close, size: 20),
                    color: StudioColors.muted,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 8),
                  child: content,
                ),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1, color: StudioColors.divider),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
