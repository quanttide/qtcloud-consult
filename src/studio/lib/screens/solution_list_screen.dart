import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../core/async_state.dart';
import '../core/studio_routes.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/async_body.dart';
import '../ui/common/studio_page.dart';
import '../ui/studio_theme.dart';

/// 方案台账：列 provider 的全部方案，响应式卡片排布，点卡片进详情。
///
/// 清单来自外壳持有的 [SolutionsController]；本页只在第一次进入时触发取数，
/// 切走再回来直接复用缓存。
class SolutionListScreen extends StatefulWidget {
  /// 构造台账页。
  const SolutionListScreen({
    super.key,
    required this.controller,
    this.consultations,
    this.owner = '',
  });

  /// 方案清单 controller。
  final SolutionsController controller;

  /// 咨询清单 controller：详情里的「用此方案发起咨询」用；未给就不显示入口。
  final ConsultationsController? consultations;

  /// 当前登录身份名：发起咨询时写入 `owner`。
  final String owner;

  @override
  State<SolutionListScreen> createState() => _SolutionListScreenState();
}

class _SolutionListScreenState extends State<SolutionListScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.ensureLoaded());
  }

  @override
  void didUpdateWidget(covariant SolutionListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // widget 被复用、controller 换了实例时，新实例还停在 idle，要重新触发取数。
    if (!identical(oldWidget.controller, widget.controller)) {
      unawaited(widget.controller.ensureLoaded());
    }
  }

  Future<void> _openDetail(Solution solution) async {
    await StudioRoutes.openSolutionDetail(
      context,
      solution: solution,
      repository: widget.controller.repository,
      onUpdated: widget.controller.updateOne,
      consultations: widget.consultations,
      solutions: widget.controller,
      owner: widget.owner,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, state.data?.length),
            Expanded(child: _body(context, state)),
          ],
        );
      },
    );
  }

  Widget _header(BuildContext context, int? count) {
    final theme = Theme.of(context);
    final horizontal = studioPageHorizontal(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 0),
      child: StudioPageHeader(
        title: '方案库',
        subtitle: '按遇到的困难选择解决方案',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null)
              Text(
                '$count 个',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            IconButton(
              onPressed: widget.controller.refresh,
              tooltip: '刷新',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AsyncState<List<Solution>> state) {
    return AsyncBody<List<Solution>>(
      state: state,
      errorTitle: '方案没拉到',
      onRetry: widget.controller.refresh,
      builder: (context, solutions) {
        if (solutions.isEmpty) {
          return const Center(child: Text('服务端还没有方案。'));
        }
        return _SolutionCards(solutions: solutions, onOpen: _openDetail);
      },
    );
  }
}

class _SolutionCards extends StatelessWidget {
  const _SolutionCards({required this.solutions, required this.onOpen});

  final List<Solution> solutions;
  final ValueChanged<Solution> onOpen;

  static const double _minCardWidth = 320;
  static const double _spacing = 16;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = studioPageHorizontal(context);
        final available = constraints.maxWidth - horizontal * 2;
        final columns = ((available + _spacing) / (_minCardWidth + _spacing))
            .floor()
            .clamp(1, 4);
        final cardWidth = (available - _spacing * (columns - 1)) / columns;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 24),
          child: Wrap(
            spacing: _spacing,
            runSpacing: _spacing,
            children: [
              for (final solution in solutions)
                SizedBox(
                  width: cardWidth,
                  child: _SolutionCard(
                    solution: solution,
                    onTap: () => onOpen(solution),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SolutionCard extends StatelessWidget {
  const _SolutionCard({required this.solution, required this.onTap});

  final Solution solution;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: StudioColors.softCard,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                solution.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (solution.isChild) ...[
                const SizedBox(height: 6),
                Text(
                  '子方案 · ${solution.parent}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
              if (solution.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  solution.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '查看详情',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: scheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
