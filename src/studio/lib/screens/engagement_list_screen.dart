import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/consultation.dart';
import '../state/consultations_controller.dart';
import '../ui/common/async_body.dart';
import '../ui/consultations/consultation_status_chip.dart';

/// 实施页：只列已关联方案的咨询，看状态、勾选进度与交付物。
class EngagementListScreen extends StatefulWidget {
  /// 构造实施页。
  const EngagementListScreen({super.key, required this.controller});

  /// 咨询清单 controller。
  final ConsultationsController controller;

  @override
  State<EngagementListScreen> createState() => _EngagementListScreenState();
}

class _EngagementListScreenState extends State<EngagementListScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.ensureLoaded());
  }

  @override
  void didUpdateWidget(covariant EngagementListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      unawaited(widget.controller.ensureLoaded());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return AsyncBody<List<Consultation>>(
          state: widget.controller.state,
          errorTitle: '实施没拉到',
          onRetry: widget.controller.refresh,
          builder: (context, all) {
            final items = widget.controller.engagements;
            if (items.isEmpty) {
              return const Center(child: Text('还没有实施中的咨询。'));
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _EngagementCard(item: items[index]),
            );
          },
        );
      },
    );
  }
}

class _EngagementCard extends StatelessWidget {
  const _EngagementCard({required this.item});

  final Consultation item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final total = item.checks.length;
    final done = item.checkedCount;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ConsultationStatusChip(status: item.status),
                const Spacer(),
                Text(
                  '方案 · ${item.solution}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.question,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              total == 0 ? '尚无实施步骤' : '已勾选 $done / $total 步',
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            if (item.delivery.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '交付 · ${item.delivery}',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (item.feedback.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '最近反馈 · ${item.feedback.last.note}',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
