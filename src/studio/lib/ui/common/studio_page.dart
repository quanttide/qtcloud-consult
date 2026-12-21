import 'package:flutter/material.dart';

import '../studio_theme.dart';

/// 页面主区的左右边距：窄屏 16，宽屏 32。
double studioPageHorizontal(BuildContext context) {
  return MediaQuery.sizeOf(context).width >= 840 ? 32 : 16;
}

/// 页面标题区：大标题 + 一行说明，右侧可放操作。
class StudioPageHeader extends StatelessWidget {
  const StudioPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  /// 页面标题。
  final String title;

  /// 标题下方的一句说明。
  final String? subtitle;

  /// 标题行右侧操作。
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.headlineMedium),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: StudioColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

/// 原型同款浅绿渐变横幅：左边标题与说明，右边主操作。
class StudioBanner extends StatelessWidget {
  const StudioBanner({
    super.key,
    required this.title,
    required this.description,
    required this.action,
  });

  /// 横幅标题。
  final String title;

  /// 横幅说明。
  final String description;

  /// 横幅操作按钮。
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [StudioColors.bannerStart, StudioColors.bannerEnd],
        ),
        border: Border.all(color: StudioColors.border),
        borderRadius: BorderRadius.circular(15),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: const Color(0xFF13533E),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: StudioColors.muted,
                ),
              ),
            ],
          );
          if (constraints.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 16), action],
            );
          }
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 16),
              action,
            ],
          );
        },
      ),
    );
  }
}
