import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import 'solution_detail_screen.dart';

/// 方案台账：列 provider 的全部方案，响应式卡片排布，点卡片进详情。
class SolutionListScreen extends StatefulWidget {
  /// 构造台账页。
  const SolutionListScreen({super.key, required this.service});

  /// 方案仓储 Port。
  final SolutionRepository service;

  @override
  State<SolutionListScreen> createState() => _SolutionListScreenState();
}

class _SolutionListScreenState extends State<SolutionListScreen> {
  late Future<List<Solution>> _solutions;

  @override
  void initState() {
    super.initState();
    _solutions = list(widget.service);
  }

  void _reload() {
    setState(() {
      _solutions = list(widget.service);
    });
  }

  Future<void> _openDetail(Solution solution) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SolutionDetailScreen(
          solution: solution,
          repository: widget.service,
        ),
      ),
    );
    if (mounted) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Solution>>(
      future: _solutions,
      builder: (context, snapshot) {
        final solutions = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, solutions?.length),
            Expanded(child: _body(context, snapshot)),
          ],
        );
      },
    );
  }

  Widget _header(BuildContext context, int? count) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
      child: Row(
        children: [
          if (count != null)
            Text(
              '$count 个',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const Spacer(),
          IconButton(
            onPressed: _reload,
            tooltip: '刷新',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AsyncSnapshot<List<Solution>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return _ErrorPanel(message: snapshot.error.toString(), onRetry: _reload);
    }
    final solutions = snapshot.data ?? const <Solution>[];
    if (solutions.isEmpty) {
      return const Center(child: Text('服务端还没有方案。'));
    }
    return _SolutionCards(solutions: solutions, onOpen: _openDetail);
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
        final horizontal = constraints.maxWidth < 600 ? 16.0 : 24.0;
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

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('方案没拉到：$message', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
