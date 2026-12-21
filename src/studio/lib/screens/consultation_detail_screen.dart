import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../data/consultation_repository.dart';
import '../domain/consultation.dart';
import '../domain/consultation_flow.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/studio_dialog.dart';
import '../ui/common/studio_form_field.dart';
import '../ui/consultations/consultation_dialogs.dart';
import '../ui/consultations/consultation_status_chip.dart';
import '../ui/studio_theme.dart';
import '../widgets/section_card.dart';

enum _ConflictChoice { loadLatest, overwrite }

/// 咨询详情：一条咨询单的问题、状态、顾问响应、实施勾选、交付与反馈都在这。
///
/// 写操作全部走 [ConsultationsController] 整条保存；进页先取一次最新，
/// 既拿到 ETag 供条件更新，也避免拿着清单里的旧内容改。
class ConsultationDetailScreen extends StatefulWidget {
  /// 构造详情页。
  const ConsultationDetailScreen({
    super.key,
    required this.consultation,
    required this.consultations,
    required this.solutions,
  });

  /// 要展示的咨询单（清单里那份，用来先出界面）。
  final Consultation consultation;

  /// 咨询清单 controller。
  final ConsultationsController consultations;

  /// 方案清单 controller：选方案与取验收标准用。
  final SolutionsController solutions;

  @override
  State<ConsultationDetailScreen> createState() =>
      _ConsultationDetailScreenState();
}

class _ConsultationDetailScreenState extends State<ConsultationDetailScreen> {
  bool _busy = false;
  String? _selectedSolution;

  @override
  void initState() {
    super.initState();
    final initial = widget.consultation.solution;
    _selectedSolution = initial.isEmpty ? null : initial;
    unawaited(widget.consultations.ensureLoaded());
    unawaited(widget.solutions.ensureLoaded());
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      final latest = await widget.consultations.refreshOne(
        widget.consultation.id,
      );
      if (latest != null && mounted && _selectedSolution == null) {
        if (latest.solution.isNotEmpty) {
          setState(() => _selectedSolution = latest.solution);
        }
      }
    } catch (_) {
      // 取最新失败不影响看手里这份；保存时数据面还会再判一次。
    }
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save(Consultation next) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.consultations.update(next);
    } on ConsultationException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isConflict) {
        await _resolveConflict(next);
      } else {
        _message(error.message);
      }
    } catch (error) {
      _message('保存失败：$error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _confirmDelete(Consultation item) async {
    if (_busy) {
      return;
    }
    final confirmed = await showStudioDialog<bool>(
      context,
      builder: (context) => StudioDialog(
        title: '删除这条咨询？',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('consultation-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: StudioColors.warn),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
        content: Text('「${item.question}」删除后不可恢复。'),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.consultations.delete(item.id);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已删除咨询')));
      Navigator.of(context).pop();
    } on ConsultationException catch (error) {
      if (mounted) {
        _message(error.message);
      }
    } catch (error) {
      if (mounted) {
        _message('删除失败：$error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resolveConflict(Consultation next) async {
    final choice = await showStudioDialog<_ConflictChoice>(
      context,
      builder: (context) => StudioDialog(
        title: '咨询已被其他人修改',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('先不改'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_ConflictChoice.loadLatest),
            child: const Text('载入最新'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(_ConflictChoice.overwrite),
            child: const Text('覆盖远端'),
          ),
        ],
        content: const Text('你打开之后，远端已经把这条咨询改过了。覆盖会丢掉对方的改动。'),
      ),
    );
    if (!mounted) {
      return;
    }
    if (choice == _ConflictChoice.loadLatest) {
      try {
        await widget.consultations.refreshOne(widget.consultation.id);
      } catch (error) {
        _message('载入最新失败：$error');
      }
      return;
    }
    if (choice == _ConflictChoice.overwrite) {
      try {
        await widget.consultations.update(next, force: true);
        _message('已覆盖远端');
      } on ConsultationException catch (error) {
        _message(error.message);
      } catch (error) {
        _message('保存失败：$error');
      }
    }
  }

  Future<void> _adopt(Consultation item, Solution solution) async {
    final steps = await showStepsDialog(
      context,
      title: '采用方案并开始实施',
      initialSteps: stepsForSolution(solution),
      confirmLabel: '开始实施',
    );
    if (steps == null || !mounted) {
      return;
    }
    await _save(adoptSolution(item, solution: solution.name, steps: steps));
  }

  Future<void> _editSteps(Consultation item, List<String> steps) async {
    final next = await showStepsDialog(context, initialSteps: steps);
    if (next == null || !mounted) {
      return;
    }
    await _save(setSteps(item, next));
  }

  Future<void> _reply(Consultation item) async {
    final reply = await showReplyDialog(context);
    if (reply == null || !mounted) {
      return;
    }
    setState(() => _selectedSolution = null);
    await _save(answerDirectly(item, reply));
  }

  Future<void> _toggle(
    Consultation item,
    int index,
    bool done,
    int stepCount,
  ) async {
    await _save(toggleStep(item, index, done, stepCount: stepCount));
  }

  Future<void> _deliver(Consultation item, List<bool> checks) async {
    if (checks.isNotEmpty && !checks.every((done) => done)) {
      _message('请先核对并勾选已完成的步骤');
      return;
    }
    final delivery = await showDeliveryDialog(context);
    if (delivery == null || !mounted) {
      return;
    }
    await _save(submitDelivery(item, delivery));
  }

  Future<void> _feedback(Consultation item) async {
    final feedback = await showFeedbackDialog(context, hope: item.hope);
    if (feedback == null || !mounted) {
      return;
    }
    await _save(submitFeedback(item, feedback));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.consultations, widget.solutions]),
      builder: (context, _) {
        final item =
            widget.consultations.byId(widget.consultation.id) ??
            widget.consultation;
        final solution = item.hasSolution
            ? widget.solutions.byName(item.solution)
            : null;
        final steps = effectiveSteps(item, solution);
        return Scaffold(
          appBar: AppBar(
            title: const Text('咨询详情'),
            actions: [
              TextButton.icon(
                key: const Key('consultation-delete-button'),
                onPressed: _busy ? null : () => _confirmDelete(item),
                style: TextButton.styleFrom(foregroundColor: StudioColors.warn),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('删除'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _summary(context, item),
                  if (item.reply.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SectionCard(
                      title: '顾问回复',
                      child: SelectableText(item.reply),
                    ),
                  ],
                  for (final feedback in item.feedback) ...[
                    const SizedBox(height: 16),
                    _feedbackCard(context, feedback),
                  ],
                  const SizedBox(height: 16),
                  _actions(context, item, solution, steps),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _summary(BuildContext context, Consultation item) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return SectionCard(
      title: '问题',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ConsultationStatusChip(status: item.status),
              if (item.urgent && !item.isResolved) ...[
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
          const SizedBox(height: 12),
          Text(
            item.question,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '希望改善　${item.hope}',
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          if (item.background.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            SelectableText(
              item.background,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
          const SizedBox(height: 20),
          _FlowSteps(status: item.status),
        ],
      ),
    );
  }

  Widget _feedbackCard(BuildContext context, ConsultationFeedback feedback) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return SectionCard(
      title:
          '反馈 · ${feedback.outcome.label}'
          '${feedback.author.isEmpty ? '' : ' · ${feedback.author}'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (feedback.note.isNotEmpty)
            Text(
              feedback.note,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          if (feedback.proof.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              feedback.proof,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _actions(
    BuildContext context,
    Consultation item,
    Solution? solution,
    List<String> steps,
  ) {
    return switch (item.status) {
      ConsultationStatus.pending => _responseSection(context, item),
      ConsultationStatus.inProgress || ConsultationStatus.verifying =>
        _implementationSection(context, item, solution, steps),
      ConsultationStatus.resolved => const SectionCard(
        title: '已解决',
        child: Text('问题已解决，可回看上面的反馈记录。'),
      ),
    };
  }

  Widget _responseSection(BuildContext context, Consultation item) {
    final theme = Theme.of(context);
    final options = widget.solutions.items;
    final current = _selectedSolution;
    final selected = current != null && options.any((s) => s.name == current)
        ? current
        : null;
    final picked = selected == null ? null : widget.solutions.byName(selected);
    return SectionCard(
      title: '顾问响应',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '可直接答复，也可以选用已有方案开始实施。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          StudioFormField(
            label: '匹配方案',
            child: DropdownButtonFormField<String>(
              key: const Key('consultation-solution-dropdown'),
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(),
              hint: const Text('选择一份方案'),
              items: [
                for (final option in options)
                  DropdownMenuItem(
                    value: option.name,
                    child: Text(
                      option.title.isEmpty ? option.name : option.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _selectedSolution = value),
            ),
          ),
          if (picked != null && picked.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              picked.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('consultation-adopt-button'),
                onPressed: _busy || picked == null
                    ? null
                    : () => _adopt(item, picked),
                icon: const Icon(Icons.play_arrow_outlined, size: 18),
                label: const Text('采用方案并开始实施'),
              ),
              OutlinedButton.icon(
                key: const Key('consultation-reply-button'),
                onPressed: _busy ? null : () => _reply(item),
                icon: const Icon(Icons.reply_outlined, size: 18),
                label: const Text('直接答复'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _implementationSection(
    BuildContext context,
    Consultation item,
    Solution? solution,
    List<String> steps,
  ) {
    final theme = Theme.of(context);
    final checks = checksFor(item, steps.length);
    final editable = item.status == ConsultationStatus.inProgress;
    final title = solution == null
        ? '验证答复'
        : '实施 · ${solution.title.isEmpty ? solution.name : solution.title}';
    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (steps.isEmpty)
            Text(
              solution == null
                  ? '这次是直接答复，不需要按方案步骤勾选。'
                  : '还没有实施步骤，可编辑清单补上，或直接提交交付物。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < steps.length; i++)
              CheckboxListTile(
                key: Key('consultation-step-$i'),
                value: checks[i],
                onChanged: editable && !_busy
                    ? (value) => _toggle(item, i, value ?? false, steps.length)
                    : null,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                title: Text(
                  steps[i],
                  style: theme.textTheme.bodyMedium?.copyWith(
                    decoration: checks[i] ? TextDecoration.lineThrough : null,
                    color: checks[i]
                        ? theme.colorScheme.onSurfaceVariant
                        : null,
                  ),
                ),
              ),
          if (item.status == ConsultationStatus.verifying &&
              item.delivery.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              '交付物　${item.delivery}',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (item.status == ConsultationStatus.inProgress)
                OutlinedButton.icon(
                  key: const Key('consultation-steps-edit-button'),
                  onPressed: _busy ? null : () => _editSteps(item, steps),
                  icon: const Icon(Icons.edit_note_outlined, size: 18),
                  label: const Text('编辑实施清单'),
                ),
              if (item.status == ConsultationStatus.inProgress)
                FilledButton.icon(
                  key: const Key('consultation-deliver-button'),
                  onPressed: _busy ? null : () => _deliver(item, checks),
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: const Text('提交交付物'),
                ),
              if (item.status == ConsultationStatus.verifying)
                FilledButton.icon(
                  key: const Key('consultation-feedback-button'),
                  onPressed: _busy ? null : () => _feedback(item),
                  icon: const Icon(Icons.rate_review_outlined, size: 18),
                  label: const Text('反馈效果'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlowSteps extends StatelessWidget {
  const _FlowSteps({required this.status});

  final ConsultationStatus status;

  static const _labels = ['提出问题', '顾问响应', '实施交付', '效果验证'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = status.index + 1;
    return Row(
      children: [
        for (var i = 0; i < _labels.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == _labels.length - 1 ? 0 : 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i < done
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${i + 1} ${_labels[i]}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: i < done
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: i < done ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
