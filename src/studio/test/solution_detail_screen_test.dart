import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_consult_studio/models/solution.dart';
import 'package:qtcloud_consult_studio/screens/solution_detail_screen.dart';

void main() {
  testWidgets('详情页展示标识、摘要与正文', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      parent: 'software-engineering',
      title: 'AI 编程',
      description: '新员工照着手册把仓库跑起来。',
      content: '## 需求\n\n仓库要能跑。',
    );

    await tester.pumpWidget(
      const MaterialApp(home: SolutionDetailScreen(solution: solution)),
    );

    expect(find.text('AI 编程'), findsOneWidget);
    expect(find.text('vibe-coding'), findsOneWidget);
    expect(find.textContaining('子方案 · software-engineering'), findsOneWidget);
    expect(find.textContaining('新员工照着手册'), findsOneWidget);
    expect(find.textContaining('仓库要能跑。'), findsOneWidget);
  });

  testWidgets('正文为空时给空态', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000002',
      name: 'problem',
      parent: '',
      title: '问题',
      description: '',
      content: '',
    );

    await tester.pumpWidget(
      const MaterialApp(home: SolutionDetailScreen(solution: solution)),
    );

    expect(find.text('正文为空。'), findsOneWidget);
  });
}
