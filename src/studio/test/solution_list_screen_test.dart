import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/screens/solution_list_screen.dart';
import 'package:qtcloud_consult_studio/services/provider_service.dart';

const List<Map<String, String>> _solutions = [
  {
    'id': '00000000-0000-4000-8000-000000000001',
    'name': 'vibe-coding',
    'parent': '',
    'title': 'AI 编程',
    'description': '新员工照着手册把仓库跑起来。',
    'content': '## 反馈\n\n仓库要能跑。',
  },
  {
    'id': '00000000-0000-4000-8000-000000000002',
    'name': 'software-engineering-collect',
    'parent': 'software-engineering',
    'title': '问题收集',
    'description': '',
    'content': '',
  },
];

ProviderService _service(List<int> statuses, {Object body = _solutions}) {
  var calls = 0;
  final client = MockClient((_) async {
    final status = statuses[calls.clamp(0, statuses.length - 1)];
    calls++;
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  return ProviderService(baseUrl: 'http://provider.test', client: client);
}

Widget _page(ProviderService service) {
  return MaterialApp(home: SolutionListScreen(service: service));
}

void main() {
  testWidgets('列出全部方案，子方案标出 parent', (tester) async {
    await tester.pumpWidget(_page(_service([200])));
    await tester.pumpAndSettle();

    expect(find.text('量潮咨询云 Studio'), findsOneWidget);
    expect(find.text('AI 编程'), findsOneWidget);
    expect(find.text('问题收集'), findsOneWidget);
    expect(find.textContaining('子方案 · software-engineering'), findsOneWidget);
  });

  testWidgets('点一条方案进详情，正文可见', (tester) async {
    await tester.pumpWidget(_page(_service([200])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AI 编程'));
    await tester.pumpAndSettle();

    expect(find.textContaining('仓库要能跑。'), findsOneWidget);
    expect(find.text('vibe-coding'), findsOneWidget);
  });

  testWidgets('拉不到给重试，重试后恢复', (tester) async {
    await tester.pumpWidget(_page(_service([503, 200])));
    await tester.pumpAndSettle();

    expect(find.textContaining('方案没拉到'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();

    expect(find.text('AI 编程'), findsOneWidget);
  });

  testWidgets('空清单给空态，不留白', (tester) async {
    await tester.pumpWidget(
      _page(_service([200], body: const <Map<String, String>>[])),
    );
    await tester.pumpAndSettle();

    expect(find.text('服务端还没有方案。'), findsOneWidget);
  });
}
