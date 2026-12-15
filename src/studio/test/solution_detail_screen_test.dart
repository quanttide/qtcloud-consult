import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/screens/solution_content_edit_screen.dart';
import 'package:qtcloud_consult_studio/screens/solution_detail_screen.dart';
import 'package:qtcloud_consult_studio/screens/solution_edit_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements SolutionRepository {
  _FakeRepository(this.solutions);

  final List<Solution> solutions;
  String? updatedId;
  Solution? updated;
  bool conflictOnce = false;
  int updateCalls = 0;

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
    updateCalls++;
    if (conflictOnce) {
      conflictOnce = false;
      throw const RepositoryRejectedError('方案已被其他人修改', status: 412);
    }
    updatedId = id;
    updated = solution;
    return solution;
  }

  @override
  Future<void> delete(String id) async {}
}

Solution _solutionWith(String id) => Solution(
  id: '00000000-0000-4000-8000-000000000$id',
  name: 'vibe-coding',
  parent: 'software-engineering',
  title: 'AI 编程',
  description: '新员工照着手册把仓库跑起来。',
  content: '## 反馈\n\n仓库要能跑。',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('详情页按基本信息与正文分区展示，正文用 Markdown 渲染', (tester) async {
    final solution = _solutionWith('011');
    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(
          solution: solution,
          repository: _FakeRepository([solution]),
        ),
      ),
    );
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();

    expect(find.text('正文为空。'), findsOneWidget);
    expect(find.byType(MarkdownBody), findsNothing);
  });

  testWidgets('详情页一键复制正文，不依赖长按选区', (tester) async {
    final solution = _solutionWith('012');
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(
          solution: solution,
          repository: _FakeRepository([solution]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('复制正文'));
    await tester.pumpAndSettle();

    expect(copied, solution.content);
    expect(find.text('已复制正文'), findsOneWidget);
  });

  testWidgets('从详情进编辑表单，正文进整屏页改，保存后回写更新', (tester) async {
    final solution = _solutionWith('013');
    final repository = _FakeRepository([solution]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionDetailScreen(solution: solution, repository: repository),
      ),
    );
    await tester.pumpAndSettle();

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

    await tester.ensureVisible(
      find.byKey(const Key('solution-content-edit-button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('solution-content-edit-button')));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionContentEditScreen), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('solution-content-editor')),
      '## 反馈\n\n新正文。',
    );
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('solution-save-button')));
    await tester.pumpAndSettle();

    expect(repository.updatedId, solution.id);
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
    final solution = _solutionWith('014');
    final repository = _FakeRepository([solution]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionEditScreen(solution: solution, repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('solution-name-field')), '');
    await tester.enterText(find.byKey(const Key('solution-title-field')), '');
    await tester.tap(find.byKey(const Key('solution-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('方案名不能为空'), findsOneWidget);
    expect(find.text('标题不能为空'), findsOneWidget);
    expect(repository.updated, isNull);
  });

  testWidgets('正文为空时阻止保存', (tester) async {
    const emptyContent = Solution(
      id: '00000000-0000-4000-8000-000000000003',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '',
    );
    final repository = _FakeRepository([emptyContent]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionEditScreen(
          solution: emptyContent,
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('solution-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('正文不能为空'), findsOneWidget);
    expect(repository.updated, isNull);
  });

  testWidgets('保存遇 412 冲突：弹窗可确认覆盖远端', (tester) async {
    final solution = _solutionWith('016');
    final repository = _FakeRepository([solution])..conflictOnce = true;

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionEditScreen(solution: solution, repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('solution-parent-field')), '');
    await tester.enterText(
      find.byKey(const Key('solution-title-field')),
      'AI 编程 2',
    );
    await tester.tap(find.byKey(const Key('solution-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('方案已被其他人修改'), findsOneWidget);
    await tester.tap(find.text('覆盖远端'));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 2);
    expect(repository.updated?.title, 'AI 编程 2');
    expect(find.byType(SolutionEditScreen), findsNothing);
  });

  testWidgets('有本地草稿时提示恢复，恢复后字段带回草稿内容', (tester) async {
    final solution = _solutionWith('017');
    SharedPreferences.setMockInitialValues({
      'solution_draft:${solution.id}': jsonEncode({
        'name': solution.name,
        'parent': solution.parent,
        'title': '草稿标题',
        'description': solution.description,
        'content': '草稿正文',
      }),
    });
    final repository = _FakeRepository([solution]);

    await tester.pumpWidget(
      MaterialApp(
        home: SolutionEditScreen(solution: solution, repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('发现未保存的草稿'), findsOneWidget);
    await tester.tap(find.text('恢复草稿'));
    await tester.pumpAndSettle();

    expect(find.text('草稿标题'), findsOneWidget);
    expect(find.textContaining('草稿正文'), findsOneWidget);
  });
}
