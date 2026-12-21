import 'package:flutter/foundation.dart';

/// 咨询问题的四个阶段，与咨询试点原型的四态一致。
enum QuestionStatus { pending, inProgress, verifying, resolved }

/// 阶段的中文名。
extension QuestionStatusLabel on QuestionStatus {
  /// 给人看的状态名。
  String get label => switch (this) {
    QuestionStatus.pending => '待响应',
    QuestionStatus.inProgress => '实施中',
    QuestionStatus.verifying => '待验证',
    QuestionStatus.resolved => '已解决',
  };
}

/// 一条咨询问题：卡在哪、希望怎样、关联哪条方案。
///
/// 关联方案用方案名而不是数组下标，方案重排或删除都不会悬空。
@immutable
class ConsultationQuestion {
  /// 构造一条咨询问题。
  const ConsultationQuestion({
    required this.id,
    required this.question,
    required this.hope,
    this.background = '',
    this.status = QuestionStatus.pending,
    this.solutionName,
    this.owner,
    this.urgent = false,
  });

  /// 问题标识。
  final String id;

  /// 卡在哪里。
  final String question;

  /// 希望有什么改善。
  final String hope;

  /// 补充背景或资料。
  final String background;

  /// 当前阶段。
  final QuestionStatus status;

  /// 关联方案的 `name`；未关联为 null。
  final String? solutionName;

  /// 负责人。
  final String? owner;

  /// 是否阻塞当前工作。
  final bool urgent;
}

/// 一次实施反馈：问题解决到什么程度、有什么证据。
@immutable
class EngagementFeedback {
  /// 构造反馈。
  const EngagementFeedback({required this.note, this.proof = ''});

  /// 试用前后有什么变化。
  final String note;

  /// 验证记录或链接。
  final String proof;
}
