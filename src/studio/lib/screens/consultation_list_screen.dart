import 'dart:async';

import 'package:flutter/material.dart';

import '../core/studio_routes.dart';
import '../domain/consultation.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/async_body.dart';
import '../ui/common/studio_page.dart';
import '../ui/consultations/consultation_status_chip.dart';
import '../ui/studio_theme.dart';

/// 咨询页：列出全部咨询单，按四态筛选；可提出问题，点卡片进详情。
class ConsultationListScreen extends StatefulWidget {
  /// 构造咨询页。
  const ConsultationListScreen({
    super.key,
    required this.controller,
    required this.solutions,
    this.owner = '',
  });

  /// 咨询清单 controller。
  final ConsultationsController controller;

  /// 方案清单 controller：详情选方案与提问的意向方案用。
  final SolutionsController solutions;

  /// 当前登录身份名：提问时写入 `owner`，并作为「只看我的」的筛选项。
  final String owner;

  @override
  State<ConsultationListScreen> createState() => _ConsultationListScreenState();
}

class _ConsultationListScreenState extends State<ConsultationListScreen> {
  ConsultationStatus? _filter;
  bool _mineOnly = false;

  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.ensureLoaded());
  }

  @override
  void didUpdateWidget(covariant ConsultationListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      unawaited(widget.controller.ensureLoaded());
    }
  }

  Future<void> _create() async {
    final created = await StudioRoutes.openConsultationCreate(
      context,
      consultations: widget.controller,
      solutions: widget.solutions,
      owner: widget.owner,
    );
    if (created == null || !mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已加入待响应列表')));
    await _openDetail(created);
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
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final items = widget.controller.items;
        final horizontal = studioPageHorizontal(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StudioPageHeader(
                    title: '咨询',
                    subtitle: 'CEO 办公室 · 问题与跟进',
                  ),
                  const SizedBox(height: 20),
                  StudioBanner(
                    title: '工作中遇到了什么困难？',
                    description: '说说卡在哪里、希望有什么变化。顾问会帮你找方案。',
                    action: FilledButton.icon(
                      key: const Key('consultation-create-button'),
                      onPressed: _create,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('提出问题'),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: _filters(context, items),
            ),
            Expanded(
              child: AsyncBody<List<Consultation>>(
                state: state,
                errorTitle: '咨询没拉到',
                onRetry: widget.controller.refresh,
                builder: (context, all) {
                  final shown = [
                    for (final item in all)
                      if ((_filter == null || item.status == _filter) &&
                          (!_mineOnly || item.owner == widget.owner))
                        item,
                  ];
                  if (shown.isEmpty) {
                    return Center(
                      child: Text(_filter == null ? '还没有咨询。' : '没有这类咨询。'),
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      12,
                      horizontal,
                      24,
                    ),
                    itemCount: shown.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) => _ConsultationCard(
                      item: shown[index],
                      onTap: () => _openDetail(shown[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _filters(BuildContext context, List<Consultation> items) {
    int count(ConsultationStatus status) =>
        items.where((item) => item.status == status).length;

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: StudioColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterTab(
                    key: const Key('consultation-filter-all'),
                    label: '全部 ${items.length}',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  for (final status in ConsultationStatus.values)
                    _FilterTab(
                      key: Key('consultation-filter-${status.wire}'),
                      label: '${status.label} ${count(status)}',
                      selected: _filter == status,
                      onTap: () => setState(() => _filter = status),
                    ),
                ],
              ),
            ),
          ),
          if (widget.owner.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 4),
              child: FilterChip(
                key: const Key('consultation-mine-filter'),
                label: const Text('只看我的'),
                selected: _mineOnly,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                backgroundColor: StudioColors.surface,
                selectedColor: StudioColors.selected,
                side: const BorderSide(color: StudioColors.border),
                labelStyle: TextStyle(
                  color: _mineOnly
                      ? StudioColors.selectedInk
                      : StudioColors.ink,
                  fontWeight: _mineOnly ? FontWeight.w600 : FontWeight.w500,
                ),
                onSelected: (value) => setState(() => _mineOnly = value),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 22),
        padding: const EdgeInsets.only(top: 10, bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? StudioColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: selected ? const Color(0xFF146448) : StudioColors.muted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  const _ConsultationCard({required this.item, required this.onTap});

  final Consultation item;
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
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ConsultationStatusChip(status: item.status),
                  if (item.urgent &&
                      item.status != ConsultationStatus.resolved) ...[
                    const SizedBox(width: 8),
                    Text(
                      '● 阻塞工作',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: StudioColors.warn,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (item.owner.isNotEmpty)
                    Text(
                      '提问人 · ${item.owner}',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.question,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (item.hope.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.hope,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.hasSolution ? '方案 · ${item.solution}' : '等待顾问响应',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: StudioColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _actionLabel(item.status),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: StudioColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: StudioColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _actionLabel(ConsultationStatus status) => switch (status) {
    ConsultationStatus.pending => '响应问题',
    ConsultationStatus.inProgress => '继续实施',
    ConsultationStatus.verifying => '反馈效果',
    ConsultationStatus.resolved => '查看结果',
  };
}
