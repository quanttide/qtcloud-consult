import 'package:flutter/material.dart';

import '../../core/async_state.dart';

/// 统一的错误面板：一行说明 + 可选的重试按钮。
///
/// 列表、实施等页面共用，不再各自抄一份。
class ErrorPanel extends StatelessWidget {
  /// 构造错误面板。
  const ErrorPanel({super.key, required this.message, this.onRetry});

  /// 给人看的错误说明。
  final String message;

  /// 重试回调；为空时不显示按钮。
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('重试')),
            ],
          ],
        ),
      ),
    );
  }
}

/// 把 [AsyncState] 渲染成加载 / 错误 / 内容三态，避免每个页面各写一套。
class AsyncBody<T> extends StatelessWidget {
  /// 构造异步内容区。
  const AsyncBody({
    super.key,
    required this.state,
    required this.builder,
    this.onRetry,
    this.errorTitle = '加载失败',
  });

  /// 当前状态。
  final AsyncState<T> state;

  /// 有数据时怎么画。
  final Widget Function(BuildContext context, T data) builder;

  /// 出错时的重试回调。
  final VoidCallback? onRetry;

  /// 错误说明的前缀，如「方案没拉到」。
  final String errorTitle;

  @override
  Widget build(BuildContext context) {
    return switch (state.phase) {
      AsyncPhase.idle ||
      AsyncPhase.loading => const Center(child: CircularProgressIndicator()),
      AsyncPhase.error => ErrorPanel(
        message: '$errorTitle：${state.error}',
        onRetry: onRetry,
      ),
      AsyncPhase.data => builder(context, state.data as T),
    };
  }
}
