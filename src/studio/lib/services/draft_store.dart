import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 编辑表单的本地草稿：手机上切出去或误退时，改动还在。
class SolutionDraft {
  /// 构造一份草稿。
  const SolutionDraft({
    required this.name,
    required this.parent,
    required this.title,
    required this.description,
    required this.content,
  });

  /// 方案名。
  final String name;

  /// 父方案；顶层为空串。
  final String parent;

  /// 标题。
  final String title;

  /// 摘要。
  final String description;

  /// Markdown 正文。
  final String content;

  /// 从 JSON 还原；字段缺失或类型不对取空串。
  factory SolutionDraft.fromJson(Map<String, dynamic> json) {
    String read(String key) {
      final value = json[key];
      return value is String ? value : '';
    }

    return SolutionDraft(
      name: read('name'),
      parent: read('parent'),
      title: read('title'),
      description: read('description'),
      content: read('content'),
    );
  }

  /// 转 JSON 落盘。
  Map<String, dynamic> toJson() => {
    'name': name,
    'parent': parent,
    'title': title,
    'description': description,
    'content': content,
  };
}

/// 草稿存取：按方案 id 存在本地存储里，成功保存后清掉。
class DraftStore {
  /// 构造草稿存储。
  const DraftStore();

  static const _prefix = 'solution_draft:';

  /// 读某个方案的草稿；没有返回 null。
  Future<SolutionDraft?> load(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$id');
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return SolutionDraft.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  /// 存一份草稿。
  Future<void> save(String id, SolutionDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$id', jsonEncode(draft.toJson()));
  }

  /// 清掉某个方案的草稿。
  Future<void> clear(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$id');
  }
}
