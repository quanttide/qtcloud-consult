import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../services/draft_store.dart';
import '../services/provider_service.dart';
import '../widgets/section_card.dart';
import 'solution_content_edit_screen.dart';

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
  final _draftStore = const DraftStore();
  late final TextEditingController _name;
  late final TextEditingController _parent;
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _content;
  bool _busy = false;
  bool _saved = false;
  bool _approvedLeave = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.solution.name);
    _parent = TextEditingController(text: widget.solution.parent ?? '');
    _title = TextEditingController(text: widget.solution.title);
    _description = TextEditingController(text: widget.solution.description);
    _content = TextEditingController(text: widget.solution.content);
    for (final controller in [
      _name,
      _parent,
      _title,
      _description,
      _content,
    ]) {
      controller.addListener(_onChanged);
    }
    _restoreDraft();
  }

  @override
  void dispose() {
    if (!_saved && _isDirty) {
      _draftStore.save(widget.solution.id, _currentDraft());
    }
    for (final controller in [
      _name,
      _parent,
      _title,
      _description,
      _content,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _isDirty {
    final parent = _parent.text.trim();
    return _name.text != widget.solution.name ||
        parent != (widget.solution.parent ?? '') ||
        _title.text != widget.solution.title ||
        _description.text != widget.solution.description ||
        _content.text != widget.solution.content;
  }

  SolutionDraft _currentDraft() => SolutionDraft(
    name: _name.text,
    parent: _parent.text,
    title: _title.text,
    description: _description.text,
    content: _content.text,
  );

  void _onChanged() {
    // 字段变了要重建一次：PopScope 的 canPop 与字数都跟着刷新。
    if (mounted) {
      setState(() {});
    }
    if (_saved) {
      return;
    }
    // 改一下就落一份草稿（本地存储，量小），不经防抖避免退出时丢最后一笔。
    if (_isDirty) {
      _draftStore.save(widget.solution.id, _currentDraft());
    } else {
      _draftStore.clear(widget.solution.id);
    }
  }

  Future<void> _restoreDraft() async {
    final draft = await _draftStore.load(widget.solution.id);
    if (!mounted || draft == null) {
      return;
    }
    final same =
        draft.name == widget.solution.name &&
        draft.parent == (widget.solution.parent ?? '') &&
        draft.title == widget.solution.title &&
        draft.description == widget.solution.description &&
        draft.content == widget.solution.content;
    if (same) {
      await _draftStore.clear(widget.solution.id);
      return;
    }
    final restore = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('发现未保存的草稿'),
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
      _name.text = draft.name;
      _parent.text = draft.parent;
      _title.text = draft.title;
      _description.text = draft.description;
      _content.text = draft.content;
    } else {
      await _draftStore.clear(widget.solution.id);
    }
  }

  Future<void> _editContent() async {
    final edited = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => SolutionContentEditScreen(initialText: _content.text),
      ),
    );
    if (edited == null || !mounted) {
      return;
    }
    setState(() => _content.text = edited);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_content.text.trim().isEmpty) {
      setState(() => _error = '正文不能为空');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final parent = _parent.text.trim();
    final edited = Solution(
      id: widget.solution.id,
      name: _name.text.trim(),
      parent: parent.isEmpty ? null : parent,
      title: _title.text.trim(),
      description: _description.text.trim(),
      content: _content.text,
    );
    try {
      final saved = await update(widget.repository, widget.solution.id, edited);
      await _finish(saved);
    } catch (error) {
      if (_isConflict(error) && mounted) {
        final choice = await _resolveConflict();
        if (choice == _ConflictChoice.overwrite) {
          try {
            final saved = await _forceUpdate(edited);
            await _finish(saved);
          } catch (retryError) {
            if (mounted) {
              setState(() => _error = retryError.toString());
            }
          }
        } else if (choice == _ConflictChoice.loadLatest && mounted) {
          Navigator.of(context).pop();
        }
      } else if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _finish(Solution saved) async {
    _saved = true;
    await _draftStore.clear(widget.solution.id);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(saved);
  }

  bool _isConflict(Object error) {
    if (error is RepositoryFailure) {
      final inner = error.repositoryError;
      return inner is RepositoryRejectedError && inner.status == 412;
    }
    return error is RepositoryRejectedError && error.status == 412;
  }

  /// 冲突后确认覆盖：有版本语义的客户端发无条件 PUT，其它仓储照常整条替换。
  Future<Solution> _forceUpdate(Solution edited) {
    final repository = widget.repository;
    if (repository is ProviderService) {
      return repository.update(widget.solution.id, edited, force: true);
    }
    return repository.update(widget.solution.id, edited);
  }

  Future<_ConflictChoice?> _resolveConflict() {
    return showDialog<_ConflictChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('方案已被其他人修改'),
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
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('放弃未保存的修改？'),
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
      _saved = true;
      await _draftStore.clear(widget.solution.id);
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
    return PopScope(
      canPop: !_isDirty || _approvedLeave,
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
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                key: const Key('solution-save-button'),
                onPressed: _busy ? null : _save,
                child: Text(_busy ? '保存中…' : '保存'),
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
                      child: Column(
                        children: [
                          TextFormField(
                            key: const Key('solution-name-field'),
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: '方案名',
                            ),
                            textInputAction: TextInputAction.next,
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? '方案名不能为空'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('solution-parent-field'),
                            controller: _parent,
                            decoration: const InputDecoration(
                              labelText: '父方案',
                              helperText: '可选；子方案名要以父方案名加 - 开头',
                            ),
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              final parent = (value ?? '').trim();
                              final name = _name.text.trim();
                              if (parent.isNotEmpty &&
                                  !name.startsWith('$parent-')) {
                                return '子方案名要以「$parent-」开头';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('solution-title-field'),
                            controller: _title,
                            decoration: const InputDecoration(labelText: '标题'),
                            textInputAction: TextInputAction.next,
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? '标题不能为空'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('solution-description-field'),
                            controller: _description,
                            decoration: const InputDecoration(labelText: '摘要'),
                            maxLines: 2,
                            textInputAction: TextInputAction.next,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SectionCard(
                      title: '正文',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _content,
                            builder: (context, value, _) {
                              final text = value.text;
                              if (text.trim().isEmpty) {
                                return Text(
                                  '正文为空。',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                );
                              }
                              return Text(
                                text,
                                maxLines: 6,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.6,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _content,
                            builder: (context, value, _) => OutlinedButton.icon(
                              key: const Key('solution-content-edit-button'),
                              onPressed: _editContent,
                              icon: const Icon(Icons.edit_note_outlined),
                              label: Text('编辑正文（共 ${value.text.length} 字）'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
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
  }
}
