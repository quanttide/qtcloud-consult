import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/state/solutions_controller.dart';

class _Repo implements SolutionRepository {
  _Repo(this.items);

  final List<Solution> items;
  int listCalls = 0;
  bool fail = false;

  @override
  Future<List<Solution>> list({String? parent}) async {
    listCalls++;
    if (fail) {
      throw const RepositoryRejectedError('服务不可用', status: 503);
    }
    return items;
  }

  @override
  Future<Solution?> get(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<Solution> create(Solution solution) async => solution;

  @override
  Future<Solution> update(String id, Solution solution) async => solution;

  @override
  Future<void> delete(String id) async {}
}

Solution _solution(String id, String title) => Solution(
  id: id,
  name: 'vibe-coding',
  title: title,
  description: '',
  content: '正文',
);

void main() {
  test('ensureLoaded 只取一次，重复调用不重拉', () async {
    final repo = _Repo([_solution('a', 'AI 编程')]);
    final controller = SolutionsController(repository: repo);

    await controller.ensureLoaded();
    await controller.ensureLoaded();

    expect(repo.listCalls, 1);
    expect(controller.state.data, hasLength(1));
  });

  test('updateOne 只替换一条，不再整表重拉', () async {
    final repo = _Repo([_solution('a', 'AI 编程'), _solution('b', '问题收集')]);
    final controller = SolutionsController(repository: repo);
    await controller.ensureLoaded();

    controller.updateOne(_solution('a', 'AI 编程改'));

    expect(repo.listCalls, 1);
    final items = controller.state.data!;
    expect(items.firstWhere((item) => item.id == 'a').title, 'AI 编程改');
    expect(items.firstWhere((item) => item.id == 'b').title, '问题收集');
  });

  test('取数失败回错误态，重试后恢复', () async {
    final repo = _Repo([_solution('a', 'AI 编程')])..fail = true;
    final controller = SolutionsController(repository: repo);

    await controller.refresh();
    expect(controller.state.hasError, isTrue);

    repo.fail = false;
    await controller.refresh();
    expect(controller.state.hasData, isTrue);
    expect(controller.state.data, hasLength(1));
  });
}
