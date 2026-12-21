import 'package:flutter/widgets.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../services/draft_store.dart';
import '../ui/solutions/solution_form_rules.dart';

/// 一次保存的结果：成功 / 冲突 / 其它失败。
sealed class SaveOutcome {
  const SaveOutcome();
}

/// 保存成功，带回服务端返回的方案。
final class SaveSuccess extends SaveOutcome {
  /// 构造成功结果。
  const SaveSuccess(this.solution);

  /// 保存后的方案。
  final Solution solution;
}

/// 保存遇 412：远端先被改过，要用户决定载入最新还是覆盖。
final class SaveConflict extends SaveOutcome {
  /// 构造冲突结果。
  const SaveConflict();
}

/// 保存失败，错误已收进 controller 的 [SolutionEditController.error]。
final class SaveFailure extends SaveOutcome {
  /// 构造失败结果。
  const SaveFailure(this.error);

  /// 原始错误。
  final Object error;
}

/// 编辑表单的状态：字段、草稿、脏标记与保存流程。
///
/// 屏只负责布局与弹窗；脏判断、草稿落盘、冲突识别与整条保存都在这里，
/// 便于单测，也让 454 行的编辑页瘦下来。
class SolutionEditController extends ChangeNotifier {
  /// 构造 controller。
  SolutionEditController({
    required this.baseline,
    required this.repository,
    DraftStore draftStore = const DraftStore(),
  }) : _draftStore = draftStore {
    name = TextEditingController(text: baseline.name);
    parent = TextEditingController(text: baseline.parent ?? '');
    title = TextEditingController(text: baseline.title);
    description = TextEditingController(text: baseline.description);
    content = TextEditingController(text: baseline.content);
    for (final field in _fields) {
      field.addListener(_onChanged);
    }
  }

  /// 编辑前的方案，用作脏判断与回写依据。
  final Solution baseline;

  /// 方案仓储 Port。
  final SolutionRepository repository;

  final DraftStore _draftStore;

  /// 方案名输入。
  late final TextEditingController name;

  /// 父方案输入。
  late final TextEditingController parent;

  /// 标题输入。
  late final TextEditingController title;

  /// 摘要输入。
  late final TextEditingController description;

  /// 正文输入。
  late final TextEditingController content;

  List<TextEditingController> get _fields => [
    name,
    parent,
    title,
    description,
    content,
  ];

  bool _busy = false;

  /// 是否正在保存。
  bool get busy => _busy;

  String? _error;

  /// 给人看的错误文案；为空表示没有错误。
  String? get error => _error;

  bool _saved = false;

  /// 是否与编辑前一致。
  bool get isDirty {
    final parentText = parent.text.trim();
    return name.text != baseline.name ||
        parentText != (baseline.parent ?? '') ||
        title.text != baseline.title ||
        description.text != baseline.description ||
        content.text != baseline.content;
  }

  /// 当前字段组成的草稿。
  SolutionDraft get currentDraft => SolutionDraft(
    name: name.text,
    parent: parent.text,
    title: title.text,
    description: description.text,
    content: content.text,
  );

  /// 当前字段组成的整条方案。
  Solution buildSolution() {
    final parentText = parent.text.trim();
    return Solution(
      id: baseline.id,
      name: name.text.trim(),
      parent: parentText.isEmpty ? null : parentText,
      title: title.text.trim(),
      description: description.text.trim(),
      content: content.text,
    );
  }

  /// 设置错误文案并刷新界面。
  void setError(String? message) {
    _error = message;
    notifyListeners();
  }

  /// 放弃改动或已保存后，不再落草稿。
  void markSaved() {
    _saved = true;
  }

  /// 读可恢复的草稿；与基线一致就清掉并回 null。
  Future<SolutionDraft?> loadRestorableDraft() async {
    final draft = await _draftStore.load(baseline.id);
    if (draft == null) {
      return null;
    }
    final same =
        draft.name == baseline.name &&
        draft.parent == (baseline.parent ?? '') &&
        draft.title == baseline.title &&
        draft.description == baseline.description &&
        draft.content == baseline.content;
    if (same) {
      await _draftStore.clear(baseline.id);
      return null;
    }
    return draft;
  }

  /// 把草稿写回字段。
  void applyDraft(SolutionDraft draft) {
    name.text = draft.name;
    parent.text = draft.parent;
    title.text = draft.title;
    description.text = draft.description;
    content.text = draft.content;
  }

  /// 清掉本地草稿。
  Future<void> discardDraft() => _draftStore.clear(baseline.id);

  /// 常规保存（带 ETag 条件更新）。
  Future<SaveOutcome> save() => _runSave(force: false);

  /// 冲突后确认覆盖（有版本语义的客户端发无条件 PUT）。
  Future<SaveOutcome> forceSave() => _runSave(force: true);

  Future<SaveOutcome> _runSave({required bool force}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final edited = buildSolution();
      final saved = force
          ? await forceUpdateSolution(repository, baseline.id, edited)
          : await update(repository, baseline.id, edited);
      _saved = true;
      await _draftStore.clear(baseline.id);
      return SaveSuccess(saved);
    } catch (error) {
      if (!force && isPreconditionConflict(error)) {
        return const SaveConflict();
      }
      _error = error.toString();
      return SaveFailure(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _onChanged() {
    notifyListeners();
    if (_saved) {
      return;
    }
    if (isDirty) {
      _draftStore.save(baseline.id, currentDraft);
    } else {
      _draftStore.clear(baseline.id);
    }
  }

  @override
  void dispose() {
    if (!_saved && isDirty) {
      _draftStore.save(baseline.id, currentDraft);
    }
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }
}
