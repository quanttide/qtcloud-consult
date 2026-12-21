import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/data/consultation_repository.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/screens/consultation_list_screen.dart';
import 'package:qtcloud_consult_studio/state/consultations_controller.dart';
import 'package:qtcloud_consult_studio/state/solutions_controller.dart';

class _FakeConsultationRepo implements ConsultationRepository {
  _FakeConsultationRepo(this.items);

  final List<Consultation> items;

  @override
  Future<List<Consultation>> list({String? status, String? solution}) async =>
      items;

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

class _FakeSolutionRepo implements SolutionRepository {
  @override
  Future<List<Solution>> list({String? parent}) async => const [];

  @override
  Future<Solution?> get(String id) async => null;

  @override
  Future<Solution> create(Solution solution) async => solution;

  @override
  Future<Solution> update(String id, Solution solution) async => solution;

  @override
  Future<void> delete(String id) async {}
}

void main() {
  testWidgets('只看我的：按登录身份名筛掉别人的咨询', (tester) async {
    final consultations = ConsultationsController(
      repository: _FakeConsultationRepo([
        const Consultation(
          id: '00000000-0000-4000-8000-000000000001',
          question: '我的问题',
          hope: '我的期望',
          owner: 'tester',
        ),
        const Consultation(
          id: '00000000-0000-4000-8000-000000000002',
          question: '同事的问题',
          hope: '同事的期望',
          owner: 'alice',
          status: ConsultationStatus.inProgress,
        ),
      ]),
    );
    final solutions = SolutionsController(repository: _FakeSolutionRepo());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConsultationListScreen(
            controller: consultations,
            solutions: solutions,
            owner: 'tester',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('我的问题'), findsOneWidget);
    expect(find.text('同事的问题'), findsOneWidget);

    await tester.tap(find.byKey(const Key('consultation-mine-filter')));
    await tester.pumpAndSettle();

    expect(find.text('我的问题'), findsOneWidget);
    expect(find.text('同事的问题'), findsNothing);
  });
}
