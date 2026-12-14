import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import 'solution_detail_screen.dart';

/// 方案台账：列 provider 的全部方案，点一条看正文。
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
    _solutions = widget.service.list();
  }

  void _reload() {
    setState(() {
      _solutions = widget.service.list();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('量潮咨询云 Studio'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: '刷新',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Solution>>(
        future: _solutions,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorPanel(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final solutions = snapshot.data ?? const <Solution>[];
          if (solutions.isEmpty) {
            return const Center(child: Text('服务端还没有方案。'));
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: solutions.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final solution = solutions[index];
              final parent = solution.parent;
              final isChild = parent != null && parent.isNotEmpty;
              return ListTile(
                title: Text(solution.title),
                subtitle: Text(
                  [
                    if (isChild) '子方案 · $parent',
                    if (solution.description.isNotEmpty) solution.description,
                  ].join('\n'),
                ),
                isThreeLine: isChild && solution.description.isNotEmpty,
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SolutionDetailScreen(solution: solution),
                    ),
                  );
                },
              );
            },
          );
        },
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
