import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../core/studio_routes.dart';
import '../state/solution_edit_controller.dart';
import '../ui/common/studio_dialog.dart';
import '../ui/solutions/solution_basic_fields.dart';
import '../ui/solutions/solution_content_section.dart';
import '../widgets/section_card.dart';

enum _ConflictChoice { loadLatest, overwrite }

/// 方案编辑表单：与详情页同序分区，整条保存基本信息与正文。
///
/// 正文不在表单里铺开——点「编辑正文」进整屏编辑页；保存按钮放在顶栏，
/// 手机键盘抬起也点得到；改动随手存本地草稿，保存成功后清掉。
class SolutionEditScreen extends StatefulWidget {
  /// 构造编辑页。
  const SolutionEditScreen({
    super.key,
    required this.solution,
    required this.repository,
  });

  /// 要编辑的方案。
  final Solution solution;

  /// 方案仓储 Port。
  final SolutionRepository repository;

  @override
  State<SolutionEditScreen> createState() => _SolutionEditScreenState();
}

class _SolutionEditScreenState extends State<SolutionEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final SolutionEditController _controller = SolutionEditController(
    baseline: widget.solution,
    repository: widget.repository,
  );
  bool _approvedLeave = false;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _restoreDraft() async {
    final draft = await _controller.loadRestorableDraft();
    if (!mounted || draft == null) {
      return;
    }
    final restore = await showStudioDialog<bool>(
      context,
      builder: (context) => StudioDialog(
        title: '发现未保存的草稿',
        content: const Text('上次改到一半退出了，要恢复那份草稿吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('丢弃草稿'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('恢复草稿'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    if (restore == true) {
      _controller.applyDraft(draft);
    } else {
      await _controller.discardDraft();
    }
  }

  Future<void> _editContent() async {
    final edited = await StudioRoutes.openContentEdit(
      context,
      initialText: _controller.content.text,
    );
    if (edited == null || !mounted) {
      return;
    }
    _controller.content.text = edited;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_controller.content.text.trim().isEmpty) {
      _controller.setError('正文不能为空');
      return;
    }
    final outcome = await _controller.save();
    if (!mounted) {
      return;
    }
    if (outcome is SaveSuccess) {
      Navigator.of(context).pop(outcome.solution);
    } else if (outcome is SaveConflict) {
      await _handleConflict();
    }
  }

  Future<void> _handleConflict() async {
    final choice = await _resolveConflict();
    if (!mounted) {
      return;
    }
    if (choice == _ConflictChoice.loadLatest) {
      Navigator.of(context).pop();
      return;
    }
    if (choice != _ConflictChoice.overwrite) {
      return;
    }
    final outcome = await _controller.forceSave();
    if (!mounted) {
      return;
    }
    if (outcome is SaveSuccess) {
      Navigator.of(context).pop(outcome.solution);
    }
  }

  Future<_ConflictChoice?> _resolveConflict() {
    return showStudioDialog<_ConflictChoice>(
      context,
      builder: (context) => StudioDialog(
        title: '方案已被其他人修改',
        content: const Text('你打开之后，远端已经把这份方案改过了。覆盖会丢掉对方的改动。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('先不保存'),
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
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final discard = await showStudioDialog<bool>(
      context,
      builder: (context) => StudioDialog(
        title: '放弃未保存的修改？',
        content: const Text('改动还没保存；放弃后草稿也会清掉。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('继续编辑'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('放弃'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      _controller.markSaved();
      await _controller.discardDraft();
      if (!mounted) {
        return;
      }
      setState(() => _approvedLeave = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return PopScope(
          canPop: !_controller.isDirty || _approvedLeave,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              _confirmDiscard();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('编辑方案'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    key: const Key('solution-save-button'),
                    onPressed: _controller.busy ? null : _save,
                    child: Text(_controller.busy ? '保存中…' : '保存'),
                  ),
                ),
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionCard(
                          title: '基本信息',
                          child: SolutionBasicFields(
                            name: _controller.name,
                            parent: _controller.parent,
                            title: _controller.title,
                            description: _controller.description,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionCard(
                          title: '正文',
                          child: SolutionContentSection(
                            content: _controller.content,
                            onEdit: _editContent,
                          ),
                        ),
                        if (_controller.error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _controller.error!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
