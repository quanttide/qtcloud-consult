import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/domain/consultation_flow.dart';

void main() {
  const base = Consultation(id: 'a', question: '问题', hope: '期望');

  test('采用方案：进入实施中、关联方案，写入实施步骤并清零勾选', () {
    final next = adoptSolution(
      base,
      solution: 'vibe-coding',
      steps: ['跑通仓库', '写手册'],
    );

    expect(next.status, ConsultationStatus.inProgress);
    expect(next.solution, 'vibe-coding');
    expect(next.steps, ['跑通仓库', '写手册']);
    expect(next.checks, [false, false]);
    expect(next.delivery, '');
  });

  test('勾选按当前步骤数补齐，忽略越界下标', () {
    final adopted = adoptSolution(
      base,
      solution: 'vibe-coding',
      steps: ['跑通仓库', '写手册'],
    );
    final checked = toggleStep(adopted, 1, true, stepCount: 2);

    expect(checked.checks, [false, true]);
    expect(toggleStep(checked, 5, true, stepCount: 2).checks, [false, true]);
    // 步骤增加后，旧勾选按新长度补齐。
    expect(checksFor(checked, 3), [false, true, false]);
  });

  test('改写实施步骤：已有勾选按位置保留，新增补未勾、缩短截断', () {
    final adopted = adoptSolution(
      base,
      solution: 'vibe-coding',
      steps: ['第一步', '第二步'],
    );
    final checked = toggleStep(adopted, 0, true, stepCount: 2);

    final expanded = setSteps(checked, ['新一步', '新二步', '新三步']);
    expect(expanded.steps, ['新一步', '新二步', '新三步']);
    expect(expanded.checks, [true, false, false]);

    final shrunk = setSteps(expanded, ['只剩一步']);
    expect(shrunk.steps, ['只剩一步']);
    expect(shrunk.checks, [true]);
  });

  test('方案实施步骤取处方里的编号步骤，去掉加粗标记；没有编号步骤退回验收标准', () {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'organization-management',
      title: '组织管理',
      description: '',
      content: '## 处方\n\n1. **列职责**——写明交付物与入口\n2. 建入口\n\n## 反馈\n\n- [ ] 验收标准\n',
    );

    expect(stepsForSolution(solution), ['列职责——写明交付物与入口', '建入口']);

    const plain = Solution(
      id: '00000000-0000-4000-8000-000000000002',
      name: 'plain',
      title: '没有编号步骤',
      description: '',
      content: '## 处方\n\n- 做一步\n\n## 反馈\n\n- [ ] 仓库能跑\n',
    );
    expect(prescriptionStepsOf(plain.content), isEmpty);
    expect(stepsForSolution(plain), ['仓库能跑']);

    const legacy = Consultation(id: 'a', question: 'q', hope: 'h');
    expect(effectiveSteps(legacy, plain), ['仓库能跑']);
    expect(effectiveSteps(legacy.copyWith(steps: const ['本单步骤']), plain), [
      '本单步骤',
    ]);
  });

  test('直接答复清空实施步骤', () {
    final adopted = adoptSolution(
      base,
      solution: 'vibe-coding',
      steps: ['第一步'],
    );
    final answered = answerDirectly(adopted, '按清单核对');
    expect(answered.steps, isEmpty);
    expect(answered.checks, isEmpty);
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
      adoptSolution(base, solution: 'vibe-coding', steps: const ['第一步']),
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
