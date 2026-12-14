import 'package:flutter/material.dart';

/// 实施页：按方案落地的实施记录；数据面还没有实施资源，先给空态占位。
class EngagementListScreen extends StatelessWidget {
  /// 构造实施页。
  const EngagementListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('实施', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '客户按方案做事，做到哪、结果怎样，都记在这里。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 48,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text('实施台账还没接入', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    '数据面还没有实施资源；接入后，每项实施的进度会列在这里。',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
