/// 一条咨询方案，字段与 provider 的 `Solution` 契约一致。
class Solution {
  /// 构造方案。
  const Solution({
    required this.id,
    required this.name,
    required this.parent,
    required this.title,
    required this.description,
    required this.content,
  });

  /// 从 provider 的 JSON 读一条方案；缺字段按空串处理。
  factory Solution.fromJson(Map<String, dynamic> json) {
    return Solution(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      parent: (json['parent'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
    );
  }

  /// UUID。
  final String id;

  /// 方案唯一标识。
  final String name;

  /// 父方案标识；顶层方案为空串。
  final String parent;

  /// 方案标题。
  final String title;

  /// 一句话摘要。
  final String description;

  /// Markdown 正文。
  final String content;

  /// 是否是子方案。
  bool get isChild => parent.isNotEmpty;
}
