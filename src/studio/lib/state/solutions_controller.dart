import 'package:quanttide_consult/quanttide_consult.dart';

import '../core/async_state.dart';
import 'async_controller.dart';

/// 方案清单的单一数据源：清单页与详情页共用一个缓存。
///
/// 详情保存后调 [updateOne] 只替换那一条，列表不再整表重拉；
/// 切换导航时不重建 controller，清单状态与滚动位置不会被清空。
class SolutionsController extends AsyncController<List<Solution>> {
  /// 构造 controller。
  SolutionsController({required this.repository});

  /// 方案仓储 Port。
  final SolutionRepository repository;

  @override
  Future<List<Solution>> load() => repository.list();

  /// 当前清单；还没加载时为空。
  List<Solution> get items => state.data ?? const <Solution>[];

  /// 按方案名找一份方案；找不到为空。
  Solution? byName(String name) {
    for (final item in items) {
      if (item.name == name) {
        return item;
      }
    }
    return null;
  }

  /// 用保存后的方案替换缓存里的同 id 条目，其它不动。
  void updateOne(Solution solution) {
    final current = state.data;
    if (current == null) {
      return;
    }
    final index = current.indexWhere((item) => item.id == solution.id);
    if (index < 0) {
      emit(AsyncState.data([...current, solution]));
      return;
    }
    final next = [
      for (var i = 0; i < current.length; i++)
        i == index ? solution : current[i],
    ];
    emit(AsyncState.data(next));
  }
}
