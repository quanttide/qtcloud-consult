import 'dart:async';

import 'package:flutter/material.dart';

import '../core/studio_routes.dart';
import '../domain/consultation.dart';
import '../domain/consultation_flow.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/async_body.dart';
import '../ui/common/studio_page.dart';
import '../ui/consultations/consultation_status_chip.dart';

/// 实施页：列出已关联方案的咨询，看状态、勾选进度与交付物，点卡片进详情继续实施。
class EngagementListScreen extends StatefulWidget {
  /// 构造实施页。
  const EngagementListScreen({
    super.key,
    required this.controller,
    required this.solutions,
  });

  /// 咨询清单 controller。
  final ConsultationsController controller;

  /// 方案清单 controller：取验收标准与方案标题用。
  final SolutionsController solutions;

  @override
  State<EngagementListScreen> createState() => _EngagementListScreenState();
}

class _EngagementListScreenState extends State<EngagementListScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.ensureLoaded());
    unawaited(widget.solutions.ensureLoaded());
  }

  @override
  void didUpdateWidget(covariant EngagementListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      unawaited(widget.controller.ensureLoaded());
    }
    if (!identical(oldWidget.solutions, widget.solutions)) {
      unawaited(widget.solutions.ensureLoaded());
    }
  }

  Future<void> _openDetail(Consultation item) {
    return StudioRoutes.openConsultationDetail(
      context,
      consultation: item,
      consultations: widget.controller,
      solutions: widget.solutions,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, widget.solutions]),
      builder: (context, _) {
        final horizontal = studioPageHorizontal(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 0),
              child: const StudioPageHeader(
                title: '实施',
                subtitle: '跟踪交付进度和使用效果',
              ),
            ),
            Expanded(
              child: AsyncBody<List<Consultation>>(
                state: widget.controller.state,
                errorTitle: '实施没拉到',
                onRetry: widget.controller.refresh,
                builder: (context, all) {
                  final items = widget.controller.engagements;
                  if (items.isEmpty) {
                    return const Center(child: Text('还没有实施中的咨询。'));
                  }
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      16,
                      horizontal,
                      24,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final solution = widget.solutions.byName(item.solution);
                      final steps = solution?.criteria ?? const <String>[];
                      final total = steps.isEmpty
                          ? item.checks.length
                          : steps.length;
                      final checks = checksFor(item, total);
                      final done = checks.where((value) => value).length;
                      final title = solution == null || solution.title.isEmpty
                          ? item.solution
                          : solution.title;
                      return _EngagementCard(
                        item: item,
                        solutionTitle: title,
                        done: done,
                        total: total,
                        onTap: () => _openDetail(item),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EngagementCard extends StatelessWidget {
  const _EngagementCard({
    required this.item,
    required this.solutionTitle,
    required this.done,
    required this.total,
    required this.onTap,
  });

  final Consultation item;
  final String solutionTitle;
  final int done;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ConsultationStatusChip(status: item.status),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '方案 · $solutionTitle',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: theme.colorScheme.primary,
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
              if (total > 0) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: done / total,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
              if (item.delivery.isNotEmpty) ...[
                const SizedBox(height: 6),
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
      ),
    );
  }
}
