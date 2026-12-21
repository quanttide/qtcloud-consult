import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/engagement.dart';
import '../state/engagements_controller.dart';
import '../ui/common/async_body.dart';

/// 实施页：数据面还没有实施资源，接空仓储时给「建设中」；有数据后按问题卡片列出。
class EngagementListScreen extends StatefulWidget {
  /// 构造实施页。
  const EngagementListScreen({super.key, required this.controller});

  /// 咨询问题 controller。
  final EngagementsController controller;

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
        return AsyncBody<List<ConsultationQuestion>>(
          state: widget.controller.state,
          errorTitle: '实施没拉到',
          onRetry: widget.controller.refresh,
          builder: (context, questions) {
            if (questions.isEmpty) {
              return const _Empty();
            }
            return _QuestionList(questions: questions);
          },
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.construction_outlined,
            size: 48,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            '建设中',
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionList extends StatelessWidget {
  const _QuestionList({required this.questions});

  final List<ConsultationQuestion> questions;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: questions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final question = questions[index];
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(question.question),
            subtitle: Text(question.hope),
            trailing: Chip(label: Text(question.status.label)),
          ),
        );
      },
    );
  }
}
