import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/screens/solution_detail_screen.dart';
import 'package:qtcloud_consult_studio/screens/solution_edit_screen.dart';

class _FakeRepository implements SolutionRepository {
  _FakeRepository(this.solutions);

  final List<Solution> solutions;
  String? updatedId;
  Solution? updated;

  @override
  Future<List<Solution>> list({String? parent}) async => solutions;

  @override
  Future<Solution?> get(String id) async {
    for (final solution in solutions) {
      if (solution.id == id) return solution;
    }
    return null;
  }

  @override
  Future<Solution> create(Solution solution) async => solution;

  @override
  Future<Solution> update(String id, Solution solution) async {
    updatedId = id;
    updated = solution;
    return solution;
  }

  @override
  Future<void> delete(String id) async {}
}

void main() {
  testWidgets('详情页按基本信息与正文分区展示，正文用 Markdown 渲染', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      parent: 'software-engineering',
      title: 'AI 编程',
      description: '新员工照着手册把仓库跑起来。',
      content: '## 反馈\n\n仓库要能跑。',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(
          solution: solution,
          repository: _FakeRepository([solution]),
        ),
      ),
    );

    expect(find.text('方案详情'), findsOneWidget);
    expect(find.text('基本信息'), findsOneWidget);
    expect(find.text('方案名'), findsOneWidget);
    expect(find.text('vibe-coding'), findsOneWidget);
    expect(find.text('父方案'), findsOneWidget);
    expect(find.text('software-engineering'), findsOneWidget);
    expect(find.text('标题'), findsOneWidget);
    expect(find.text('AI 编程'), findsOneWidget);
    expect(find.text('摘要'), findsOneWidget);
    expect(find.text('新员工照着手册把仓库跑起来。'), findsOneWidget);
    expect(find.text('正文'), findsOneWidget);
    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.textContaining('仓库要能跑。'), findsOneWidget);
  });

  testWidgets('正文为空时给空态', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000002',
      name: 'problem',
      title: '问题',
      description: '',
      content: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(
          solution: solution,
          repository: _FakeRepository([solution]),
        ),
      ),
    );

    expect(find.text('正文为空。'), findsOneWidget);
    expect(find.byType(MarkdownBody), findsNothing);
  });

  testWidgets('从详情进编辑表单，保存后回写更新', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      parent: 'software-engineering',
      title: 'AI 编程',
      description: '旧摘要',
      content: '## 反馈\n\n旧正文。',
    );
    final repository = _FakeRepository([solution]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(solution: solution, repository: repository),
      ),
    );

    await tester.tap(find.byTooltip('编辑方案'));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionEditScreen), findsOneWidget);
    expect(find.text('基本信息'), findsOneWidget);
    expect(find.text('正文'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('solution-name-field')),
      'vibe-coding-2',
    );
    await tester.enterText(find.byKey(const Key('solution-parent-field')), '');
    await tester.enterText(
      find.byKey(const Key('solution-title-field')),
      'AI 编程 2',
    );
    await tester.enterText(
      find.byKey(const Key('solution-description-field')),
      '新摘要',
    );
    await tester.enterText(
      find.byKey(const Key('solution-content-field')),
      '## 反馈\n\n新正文。',
    );
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();

    expect(repository.updatedId, '00000000-0000-4000-8000-000000000001');
    expect(repository.updated?.name, 'vibe-coding-2');
    expect(repository.updated?.parent, isNull);
    expect(repository.updated?.title, 'AI 编程 2');
    expect(repository.updated?.description, '新摘要');
    expect(repository.updated?.content, '## 反馈\n\n新正文。');
    expect(find.byType(SolutionEditScreen), findsNothing);
    expect(find.text('AI 编程 2'), findsOneWidget);
    expect(find.textContaining('新正文。'), findsOneWidget);
  });

  testWidgets('编辑表单必填校验阻止保存', (tester) async {
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '旧正文。',
    );
    final repository = _FakeRepository([solution]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionEditScreen(solution: solution, repository: repository),
      ),
    );

    await tester.enterText(find.byKey(const Key('solution-name-field')), '');
    await tester.enterText(find.byKey(const Key('solution-title-field')), '');
    await tester.enterText(find.byKey(const Key('solution-content-field')), '');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();

    expect(find.text('方案名不能为空'), findsOneWidget);
    expect(find.text('标题不能为空'), findsOneWidget);
    expect(find.text('正文不能为空'), findsOneWidget);
    expect(repository.updated, isNull);
  });
}
