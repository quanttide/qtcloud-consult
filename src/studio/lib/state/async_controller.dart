import 'package:flutter/foundation.dart';

import '../core/async_state.dart';

/// 列表类 controller 的公共骨架：持有 [AsyncState]，负责首次加载与重试。
///
/// 子类只实现 [load]，并可在数据变化时用 [emit] 发布新状态。
abstract class AsyncController<T> extends ChangeNotifier {
  AsyncState<T> _state = const AsyncState.idle();

  /// 当前状态。
  AsyncState<T> get state => _state;

  /// 取一次数据；子类实现。
  @protected
  Future<T> load();

  /// 还没取过才取；已加载或出错都不自动重试。
  Future<void> ensureLoaded() async {
    if (_state.isIdle) {
      await refresh();
    }
  }

  /// 重新取一次。
  Future<void> refresh() async {
    emit(const AsyncState.loading());
    try {
      emit(AsyncState.data(await load()));
    } catch (error) {
      emit(AsyncState.error(error));
    }
  }

  /// 发布新状态并通知界面。
  @protected
  void emit(AsyncState<T> next) {
    _state = next;
    notifyListeners();
  }
}
