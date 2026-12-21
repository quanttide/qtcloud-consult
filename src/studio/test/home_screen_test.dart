import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/data/consultation_repository.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/screens/home_screen.dart';
import 'package:qtcloud_consult_studio/services/provider_service.dart';
import 'package:qtcloud_consult_studio/state/consultations_controller.dart';
import 'package:qtcloud_consult_studio/state/solutions_controller.dart';

const List<Map<String, String>> _solutions = [
  {
    'id': '00000000-0000-4000-8000-000000000001',
    'name': 'vibe-coding',
    'parent': '',
    'title': 'AI 编程',
    'description': '新员工照着手册把仓库跑起来。',
    'content': '## 反馈\n\n仓库要能跑。',
  },
];

ProviderService _service() {
  final client = MockClient(
    (_) async => http.Response(
      jsonEncode(_solutions),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  );
  return ProviderService(baseUrl: 'http://provider.test', client: client);
}

Widget _page() {
  return MaterialApp(
    home: HomeScreen(
      solutions: SolutionsController(repository: _service()),
      consultations: ConsultationsController(repository: _EmptyConsultations()),
    ),
  );
}

/// 咨询页要有个空仓储，免得测试里发真请求。
class _EmptyConsultations implements ConsultationRepository {
  @override
  Future<List<Consultation>> list({String? status, String? solution}) async {
    return const <Consultation>[];
  }

  @override
  Future<Consultation?> get(String id) async => null;

  @override
  Future<Consultation> create(Consultation consultation) async => consultation;

  @override
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  }) async => consultation;

  @override
  Future<void> delete(String id) async {}
}

void main() {
  testWidgets('窄屏底部导航含方案与实施，默认进方案', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    expect(find.text('量潮咨询云 Studio'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('咨询'), findsOneWidget);
    expect(find.text('方案'), findsWidgets);
    expect(find.text('实施'), findsOneWidget);
    expect(find.text('AI 编程'), findsOneWidget);
  });

  testWidgets('点实施切到实施页，点回方案恢复台账', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    await tester.tap(find.text('实施'));
    await tester.pumpAndSettle();

    expect(find.text('还没有实施中的咨询。'), findsOneWidget);
    expect(find.text('AI 编程'), findsNothing);

    await tester.tap(find.text('方案'));
    await tester.pumpAndSettle();

    expect(find.text('AI 编程'), findsOneWidget);
  });

  testWidgets('宽屏用侧边导航，不出现底部导航栏', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.text('咨询'), findsWidgets);
    expect(find.text('方案'), findsWidgets);
    expect(find.text('实施'), findsOneWidget);
    expect(find.text('AI 编程'), findsOneWidget);
  });
}
