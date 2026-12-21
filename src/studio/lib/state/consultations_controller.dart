import '../core/async_state.dart';
import '../data/consultation_repository.dart';
import '../domain/consultation.dart';
import 'async_controller.dart';

/// 咨询清单的 controller：咨询页、详情与实施页共用一份数据。
class ConsultationsController extends AsyncController<List<Consultation>> {
  /// 构造 controller。
  ConsultationsController({required this.repository});

  /// 咨询仓储 Port。
  final ConsultationRepository repository;

  @override
  Future<List<Consultation>> load() => repository.list();

  /// 当前清单；还没加载时为空。
  List<Consultation> get items => state.data ?? const <Consultation>[];

  /// 有关联方案、进入实施的咨询。
  List<Consultation> get engagements => [
    for (final item in items)
      if (item.hasSolution) item,
  ];

  /// 按 id 找当前缓存里的咨询单。
  Consultation? byId(String id) {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  /// 新建一条咨询，成功后放进缓存。
  Future<Consultation> create(Consultation draft) async {
    final created = await repository.create(draft);
    if (state.data == null) {
      // 清单还没拉过：先补拉一次全量，失败时至少把刚建的一条放进缓存。
      await refresh();
      if (state.data == null) {
        insertOne(created);
      } else {
        updateOne(created);
      }
      return created;
    }
    insertOne(created);
    return created;
  }

  /// 整条保存改动，成功后替换缓存里的同一条。
  Future<Consultation> update(Consultation edited, {bool force = false}) async {
    final saved = await repository.update(edited.id, edited, force: force);
    updateOne(saved);
    return saved;
  }

  /// 删除一条咨询，成功后从缓存里移除。
  Future<void> delete(String id) async {
    await repository.delete(id);
    removeOne(id);
  }

  /// 从缓存里移除同 id 条目，其它不动。
  void removeOne(String id) {
    final current = state.data;
    if (current == null) {
      return;
    }
    emit(
      AsyncState.data(
        _sorted([
          for (final item in current)
            if (item.id != id) item,
        ]),
      ),
    );
  }

  /// 重新取一条并回写缓存；用于进详情时刷新 ETag 与最新内容。
  Future<Consultation?> refreshOne(String id) async {
    final latest = await repository.get(id);
    if (latest != null) {
      updateOne(latest);
    }
    return latest;
  }

  /// 把一条咨询放进缓存并保持与 provider 一致的排序：待响应在前，同状态按 id。
  void insertOne(Consultation consultation) {
    final current = state.data ?? const <Consultation>[];
    final rest = [
      for (final item in current)
        if (item.id != consultation.id) item,
    ];
    emit(AsyncState.data(_sorted([consultation, ...rest])));
  }

  /// 用新状态替换缓存里的同 id 条目，其它不动。
  void updateOne(Consultation consultation) {
    final current = state.data;
    if (current == null) {
      emit(AsyncState.data([consultation]));
      return;
    }
    final index = current.indexWhere((item) => item.id == consultation.id);
    if (index < 0) {
      insertOne(consultation);
      return;
    }
    final next = [
      for (var i = 0; i < current.length; i++)
        i == index ? consultation : current[i],
    ];
    emit(AsyncState.data(_sorted(next)));
  }

  List<Consultation> _sorted(List<Consultation> list) {
    final copy = [...list];
    copy.sort((a, b) {
      final byStatus = a.status.index.compareTo(b.status.index);
      return byStatus != 0 ? byStatus : a.id.compareTo(b.id);
    });
    return copy;
  }
}
