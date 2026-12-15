import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_consult_studio/screens/solution_content_edit_screen.dart';

void main() {
  testWidgets('正文编辑页整屏编辑，字数随输入更新', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SolutionContentEditScreen(initialText: '旧正文')),
    );

    expect(find.text('编辑正文'), findsOneWidget);
    expect(find.text('共 3 字'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('solution-content-editor')),
      '## 困境\n\n新正文更长。',
    );
    await tester.pump();

    expect(find.text('共 13 字'), findsOneWidget);
  });

  testWidgets('粘贴替换：预览确认后整篇替换', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.getData') {
            return {'text': '剪贴板里的整篇正文'};
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      const MaterialApp(home: SolutionContentEditScreen(initialText: '旧正文')),
    );

    await tester.tap(find.byTooltip('正文操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('粘贴替换正文'));
    await tester.pumpAndSettle();

    expect(find.text('替换整篇正文'), findsOneWidget);
    expect(find.textContaining('剪贴板里的整篇正文'), findsOneWidget);
    await tester.tap(find.text('替换正文'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const Key('solution-content-editor')),
    );
    expect(field.controller?.text, '剪贴板里的整篇正文');
    expect(find.text('共 9 字'), findsOneWidget);
  });

  testWidgets('改过正文后返回要确认放弃', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const SolutionContentEditScreen(initialText: '旧正文'),
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('solution-content-editor')),
      '改过的新正文',
    );
    await tester.pump();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();

    expect(find.text('放弃未保存的修改？'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionContentEditScreen), findsOneWidget);

    await navigator.maybePop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('放弃'));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionContentEditScreen), findsNothing);
  });
}
