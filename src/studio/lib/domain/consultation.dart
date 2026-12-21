import 'package:flutter/foundation.dart';

/// 咨询单的四个阶段，与 provider 的 `status` 取值一一对应。
enum ConsultationStatus { pending, inProgress, verifying, resolved }

/// 状态与线上取值的互转与中文名。
extension ConsultationStatusX on ConsultationStatus {
  /// 接口里的取值。
  String get wire => switch (this) {
    ConsultationStatus.pending => 'pending',
    ConsultationStatus.inProgress => 'in_progress',
    ConsultationStatus.verifying => 'verifying',
    ConsultationStatus.resolved => 'resolved',
  };

  /// 给人看的状态名。
  String get label => switch (this) {
    ConsultationStatus.pending => '待响应',
    ConsultationStatus.inProgress => '实施中',
    ConsultationStatus.verifying => '待验证',
    ConsultationStatus.resolved => '已解决',
  };

  /// 从接口取值还原；认不出的按待响应。
  static ConsultationStatus parse(Object? raw) => switch (raw) {
    'in_progress' => ConsultationStatus.inProgress,
    'verifying' => ConsultationStatus.verifying,
    'resolved' => ConsultationStatus.resolved,
    _ => ConsultationStatus.pending,
  };
}

/// 一次实施反馈：问题解决到什么程度、有什么证据。
@immutable
class ConsultationFeedback {
  /// 构造一次反馈。
  const ConsultationFeedback({
    this.result = '',
    this.note = '',
    this.proof = '',
  });

  /// resolved / partial / unresolved。
  final String result;

  /// 试用前后有什么变化。
  final String note;

  /// 验证记录或链接。
  final String proof;

  /// 从接口对象还原。
  factory ConsultationFeedback.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key] is String ? json[key] as String : '';
    return ConsultationFeedback(
      result: read('result'),
      note: read('note'),
      proof: read('proof'),
    );
  }
}

/// 一条咨询单：问题本身 + 实施状态 + 交付与反馈，对应 provider 的 `Consultation`。
@immutable
class Consultation {
  /// 构造一条咨询。
  const Consultation({
    required this.id,
    required this.question,
    required this.hope,
    this.background = '',
    this.status = ConsultationStatus.pending,
    this.solution = '',
    this.owner = '',
    this.urgent = false,
    this.reply = '',
    this.checks = const [],
    this.delivery = '',
    this.feedback = const [],
  });

  /// 咨询标识。
  final String id;

  /// 卡在哪里。
  final String question;

  /// 希望有什么改善。
  final String hope;

  /// 补充背景或资料。
  final String background;

  /// 当前阶段。
  final ConsultationStatus status;

  /// 关联方案的 `name`；未关联为空串。
  final String solution;

  /// 负责人。
  final String owner;

  /// 是否阻塞当前工作。
  final bool urgent;

  /// 顾问直接答复。
  final String reply;

  /// 实施步骤勾选，按关联方案的步骤顺序。
  final List<bool> checks;

  /// 交付物说明或资料链接。
  final String delivery;

  /// 实施反馈列表。
  final List<ConsultationFeedback> feedback;

  /// 是否已关联方案（实施页只看这些）。
  bool get hasSolution => solution.isNotEmpty;

  /// 已勾选的步骤数。
  int get checkedCount => checks.where((done) => done).length;

  /// 从接口对象还原；字段缺失取安全默认。
  factory Consultation.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key] is String ? json[key] as String : '';
    final rawChecks = json['checks'];
    final rawFeedback = json['feedback'];
    return Consultation(
      id: read('id'),
      question: read('question'),
      hope: read('hope'),
      background: read('background'),
      status: ConsultationStatusX.parse(json['status']),
      solution: read('solution'),
      owner: read('owner'),
      urgent: json['urgent'] is bool ? json['urgent'] as bool : false,
      reply: read('reply'),
      checks: rawChecks is List
          ? [for (final item in rawChecks) item == true]
          : const [],
      delivery: read('delivery'),
      feedback: rawFeedback is List
          ? [
              for (final item in rawFeedback)
                if (item is Map<String, dynamic>)
                  ConsultationFeedback.fromJson(item),
            ]
          : const [],
    );
  }
}
