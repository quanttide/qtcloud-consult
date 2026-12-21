import 'package:flutter/foundation.dart';

/// 一次异步取数的状态：尚未开始 / 加载中 / 有数据 / 出错。
///
/// 页面不再各自持有 `Future` 与 `FutureBuilder`，统一用这个值表达，
/// 好让同一个 controller 被多个页面共享。
enum AsyncPhase { idle, loading, data, error }

/// 与 [AsyncPhase] 配套的一格状态：数据、错误二选一。
@immutable
class AsyncState<T> {
  /// 尚未发过请求。
  const AsyncState.idle() : phase = AsyncPhase.idle, data = null, error = null;

  /// 请求进行中。
  const AsyncState.loading()
    : phase = AsyncPhase.loading,
      data = null,
      error = null;

  /// 请求成功，带上数据。
  const AsyncState.data(T value)
    : phase = AsyncPhase.data,
      data = value,
      error = null;

  /// 请求失败。
  const AsyncState.error(Object reason)
    : phase = AsyncPhase.error,
      data = null,
      error = reason;

  /// 当前阶段。
  final AsyncPhase phase;

  /// 成功时的数据；其它阶段为 null。
  final T? data;

  /// 失败时的错误；其它阶段为 null。
  final Object? error;

  /// 是否还没发过请求。
  bool get isIdle => phase == AsyncPhase.idle;

  /// 是否正在加载。
  bool get isLoading => phase == AsyncPhase.loading;

  /// 是否已有数据。
  bool get hasData => phase == AsyncPhase.data;

  /// 是否出错。
  bool get hasError => phase == AsyncPhase.error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AsyncState<T> &&
          other.phase == phase &&
          other.data == data &&
          other.error == error;

  @override
  int get hashCode => Object.hash(phase, data, error);
}
