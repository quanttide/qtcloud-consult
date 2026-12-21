import 'consultation.dart';

export 'solution_steps.dart';

/// 咨询单状态流转的纯变换集合：采用方案、勾选步骤、直接答复、交付与反馈。
///
/// 这些都是从一条咨询单算出下一条，不碰网络与界面，便于单测与复用。

/// 把咨询单里保存的勾选补齐到当前步骤数，缺的按未勾选。
///
/// 步骤是本单的实施清单（旧数据退回方案步骤）；方案改过正文后，
/// 旧勾选可能比新步骤短，读的时候统一补成同一长度。
List<bool> checksFor(Consultation item, int stepCount) => [
  for (var i = 0; i < stepCount; i++) i < item.checks.length && item.checks[i],
];

/// 采用方案并开始实施：关联方案、进入实施中，写入本次实施步骤并清零勾选。
Consultation adoptSolution(
  Consultation item, {
  required String solution,
  required List<String> steps,
}) {
  return item.copyWith(
    status: ConsultationStatus.inProgress,
    solution: solution,
    steps: steps,
    checks: List<bool>.filled(steps.length, false),
    delivery: '',
  );
}

/// 改写本单的实施步骤：已有勾选按位置保留，新增步骤按未勾选补齐，缩短时截断。
Consultation setSteps(Consultation item, List<String> steps) {
  final checks = [
    for (var i = 0; i < steps.length; i++)
      i < item.checks.length && item.checks[i],
  ];
  return item.copyWith(steps: steps, checks: checks);
}

/// 勾选或取消第 [index] 步；按当前步骤数补齐勾选列表。
Consultation toggleStep(
  Consultation item,
  int index,
  bool done, {
  required int stepCount,
}) {
  final checks = checksFor(item, stepCount);
  if (index < 0 || index >= checks.length) {
    return item;
  }
  checks[index] = done;
  return item.copyWith(checks: checks);
}

/// 直接答复：不关联方案，把答复写进交付物并进入待验证。
Consultation answerDirectly(Consultation item, String reply) {
  return item.copyWith(
    status: ConsultationStatus.verifying,
    solution: '',
    reply: reply,
    delivery: reply,
    checks: const [],
    steps: const [],
  );
}

/// 提交交付物：进入待验证。
Consultation submitDelivery(Consultation item, String delivery) {
  return item.copyWith(
    status: ConsultationStatus.verifying,
    delivery: delivery,
  );
}

/// 追加一次反馈：已解决进入已解决；部分解决或未解决退回待响应。
Consultation submitFeedback(Consultation item, ConsultationFeedback feedback) {
  return item.copyWith(
    status: feedback.outcome == FeedbackResult.resolved
        ? ConsultationStatus.resolved
        : ConsultationStatus.pending,
    feedback: [...item.feedback, feedback],
  );
}
