import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/state/solution_edit_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo implements SolutionRepository {
  _Repo(this.solution);

  final Solution solution;
  bool conflictOnce = false;
  int updateCalls = 0;

  @override
  Future<List<Solution>> list({String? parent}) async => [solution];

  @override
  Future<Solution?> get(String id) async => solution;

  @override
  Future<Solution> create(Solution value) async => value;

  @override
  Future<Solution> update(String id, Solution value) async {
    updateCalls++;
    if (conflictOnce) {
      conflictOnce = false;
      throw const RepositoryRejectedError('方案已被其他人修改', status: 412);
    }
    return value;
  }

  @override
  Future<void> delete(String id) async {}
}

Solution _solution() => const Solution(
  id: '00000000-0000-4000-8000-000000000001',
  name: 'software-engineering-vibe-coding',
  parent: 'software-engineering',
  title: 'AI 编程',
  description: '摘要',
  content: '正文',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('initial 不脏；改标题后变脏，buildSolution 去掉首尾空白', () {
    final controller = SolutionEditController(
      baseline: _solution(),
      repository: _Repo(_solution()),
    );

    expect(controller.isDirty, isFalse);
    controller.title.text = '  新标题  ';

    expect(controller.isDirty, isTrue);
    expect(controller.buildSolution().title, '新标题');
    expect(controller.buildSolution().parent, 'software-engineering');
  });

  test('保存成功回 SaveSuccess 并清掉草稿', () async {
    final controller = SolutionEditController(
      baseline: _solution(),
      repository: _Repo(_solution()),
    );
    controller.title.text = '新标题';

    final outcome = await controller.save();

    expect(outcome, isA<SaveSuccess>());
    expect((outcome as SaveSuccess).solution.title, '新标题');
    expect(
      await const DraftStoreProbe().has('00000000-0000-4000-8000-000000000001'),
      isFalse,
    );
  });

  test('412 冲突回 SaveConflict，forceSave 后成功', () async {
    final repo = _Repo(_solution())..conflictOnce = true;
    final controller = SolutionEditController(
      baseline: _solution(),
      repository: repo,
    );
    controller.title.text = '新标题';

    final outcome = await controller.save();
    expect(outcome, isA<SaveConflict>());

    final forced = await controller.forceSave();
    expect(forced, isA<SaveSuccess>());
    expect(repo.updateCalls, 2);
  });
}

/// 直接查本地草稿键是否还在，避免把内部实现暴露出去。
class DraftStoreProbe {
  const DraftStoreProbe();

  Future<bool> has(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('solution_draft:$id') != null;
  }
}
