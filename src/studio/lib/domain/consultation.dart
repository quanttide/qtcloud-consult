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

/// 反馈结果的三种取值，与 provider 的 `result` 一一对应。
enum FeedbackResult {
  resolved('resolved', '已解决'),
  partial('partial', '部分解决'),
  unresolved('unresolved', '未解决');

  const FeedbackResult(this.wire, this.label);

  /// 接口里的取值。
  final String wire;

  /// 给人看的结果名。
  final String label;

  /// 从接口取值还原；认不出的按未解决，免得误判为已解决。
  static FeedbackResult parse(Object? raw) => switch (raw) {
    'resolved' => FeedbackResult.resolved,
    'partial' => FeedbackResult.partial,
    _ => FeedbackResult.unresolved,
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
    this.author = '',
  });

  /// resolved / partial / unresolved。
  final String result;

  /// 这次反馈的结论分类。
  FeedbackResult get outcome => FeedbackResult.parse(result);

  /// 试用前后有什么变化。
  final String note;

  /// 验证记录或链接。
  final String proof;

  /// 反馈人；服务端按调用方身份回填，客户端不填。
  final String author;

  /// 从接口对象还原。
  factory ConsultationFeedback.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key] is String ? json[key] as String : '';
    return ConsultationFeedback(
      result: read('result'),
      note: read('note'),
      proof: read('proof'),
      author: read('author'),
    );
  }

  /// 转成接口对象。
  Map<String, dynamic> toJson() => {
    'result': result,
    'note': note,
    'proof': proof,
    'author': author,
  };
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
    this.steps = const [],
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

  /// 实施步骤勾选，与 [steps] 一一对应。
  final List<bool> checks;

  /// 本单的实施步骤：针对这条问题从方案处方裁剪出的具体动作。
  final List<String> steps;

  /// 交付物说明或资料链接。
  final String delivery;

  /// 实施反馈列表。
  final List<ConsultationFeedback> feedback;

  /// 是否已关联方案（实施页只看这些）。
  bool get hasSolution => solution.isNotEmpty;

  /// 是否已解决。
  bool get isResolved => status == ConsultationStatus.resolved;

  /// 已勾选的步骤数。
  int get checkedCount => checks.where((done) => done).length;

  /// 复制一份并改其中若干字段。
  Consultation copyWith({
    String? id,
    String? question,
    String? hope,
    String? background,
    ConsultationStatus? status,
    String? solution,
    String? owner,
    bool? urgent,
    String? reply,
    List<bool>? checks,
    List<String>? steps,
    String? delivery,
    List<ConsultationFeedback>? feedback,
  }) {
    return Consultation(
      id: id ?? this.id,
      question: question ?? this.question,
      hope: hope ?? this.hope,
      background: background ?? this.background,
      status: status ?? this.status,
      solution: solution ?? this.solution,
      owner: owner ?? this.owner,
      urgent: urgent ?? this.urgent,
      reply: reply ?? this.reply,
      checks: checks ?? this.checks,
      steps: steps ?? this.steps,
      delivery: delivery ?? this.delivery,
      feedback: feedback ?? this.feedback,
    );
  }

  /// 转成接口对象；字段口径与 provider 的 `Consultation` 一致。
  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'hope': hope,
    'background': background,
    'status': status.wire,
    'solution': solution,
    'owner': owner,
    'urgent': urgent,
    'reply': reply,
    'checks': checks,
    'steps': steps,
    'delivery': delivery,
    'feedback': [for (final item in feedback) item.toJson()],
  };

  /// 从接口对象还原；字段缺失取安全默认。
  factory Consultation.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key] is String ? json[key] as String : '';
    final rawChecks = json['checks'];
    final rawSteps = json['steps'];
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
      steps: rawSteps is List
          ? [
              for (final item in rawSteps)
                if (item is String && item.trim().isNotEmpty) item,
            ]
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
