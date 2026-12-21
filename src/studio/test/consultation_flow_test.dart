import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/domain/consultation_flow.dart';

void main() {
  const base = Consultation(id: 'a', question: '问题', hope: '期望');

  test('采用方案：进入实施中、关联方案、按步骤数初始化勾选', () {
    final next = adoptSolution(base, solution: 'vibe-coding', stepCount: 2);

    expect(next.status, ConsultationStatus.inProgress);
    expect(next.solution, 'vibe-coding');
    expect(next.checks, [false, false]);
    expect(next.delivery, '');
  });

  test('勾选按当前步骤数补齐，忽略越界下标', () {
    final adopted = adoptSolution(base, solution: 'vibe-coding', stepCount: 2);
    final checked = toggleStep(adopted, 1, true, stepCount: 2);

    expect(checked.checks, [false, true]);
    expect(toggleStep(checked, 5, true, stepCount: 2).checks, [false, true]);
    // 方案增加验收标准后，旧勾选按新长度补齐。
    expect(checksFor(checked, 3), [false, true, false]);
  });

  test('直接答复：不关联方案，进入待验证并把答复作为交付物', () {
    final answered = answerDirectly(base, '按清单逐项核对');

    expect(answered.status, ConsultationStatus.verifying);
    expect(answered.solution, '');
    expect(answered.reply, '按清单逐项核对');
    expect(answered.delivery, '按清单逐项核对');
  });

  test('提交交付物进入待验证', () {
    final delivered = submitDelivery(
      adoptSolution(base, solution: 'vibe-coding', stepCount: 1),
      '清单链接',
    );

    expect(delivered.status, ConsultationStatus.verifying);
    expect(delivered.delivery, '清单链接');
  });

  test('反馈已解决进入已解决；部分解决或未解决退回待响应并追加记录', () {
    final verifying = submitDelivery(base, '清单链接');

    final resolved = submitFeedback(
      verifying,
      const ConsultationFeedback(
        result: 'resolved',
        note: '能独立跟进',
        proof: '链接',
      ),
    );
    expect(resolved.status, ConsultationStatus.resolved);
    expect(resolved.feedback, hasLength(1));
    expect(resolved.feedback.single.result, 'resolved');

    final partial = submitFeedback(
      resolved,
      const ConsultationFeedback(result: 'partial', note: '偶尔还会漏'),
    );
    expect(partial.status, ConsultationStatus.pending);
    expect(partial.feedback, hasLength(2));
    expect(partial.feedback.last.note, '偶尔还会漏');
  });
}
