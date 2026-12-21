import 'dart:async';

import 'package:flutter/material.dart';

import '../core/studio_routes.dart';
import '../domain/consultation.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/async_body.dart';
import '../ui/consultations/consultation_status_chip.dart';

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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            _filters(context, items),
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: shown.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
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

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '工作中遇到了什么困难？',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            key: const Key('consultation-create-button'),
            onPressed: _create,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('提出问题'),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context, List<Consultation> items) {
    int count(ConsultationStatus status) =>
        items.where((item) => item.status == status).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ChoiceChip(
            label: Text('全部 ${items.length}'),
            selected: _filter == null,
            onSelected: (_) => setState(() => _filter = null),
          ),
          for (final status in ConsultationStatus.values)
            ChoiceChip(
              label: Text('${status.label} ${count(status)}'),
              selected: _filter == status,
              onSelected: (_) => setState(() => _filter = status),
            ),
          if (widget.owner.isNotEmpty)
            FilterChip(
              key: const Key('consultation-mine-filter'),
              label: const Text('只看我的'),
              selected: _mineOnly,
              onSelected: (value) => setState(() => _mineOnly = value),
            ),
        ],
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
          padding: const EdgeInsets.all(16),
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
                        color: const Color(0xFFB45231),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (item.owner.isNotEmpty)
                    Text(
                      item.owner,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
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
              if (item.hope.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.hope,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.hasSolution ? '方案 · ${item.solution}' : '等待顾问响应',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
