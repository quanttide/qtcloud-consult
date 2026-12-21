import 'package:flutter/foundation.dart';

/// 登录态：只保存令牌与是否已登录，登录动作仍由登录页驱动。
///
/// 外壳订阅它来切换登录页与台账；仓库按令牌创建一次，重建外壳时不再换实例，
/// 条件更新用的 ETag 才不会丢。
class SessionController extends ChangeNotifier {
  String? _token;

  /// 当前令牌；未登录为 null。
  String? get token => _token;

  /// 是否已登录。
  bool get signedIn => _token != null;

  /// 记下登录拿到的令牌。
  void signIn(String token) {
    if (_token == token) {
      return;
    }
    _token = token;
    notifyListeners();
  }

  /// 退出登录。
  void signOut() {
    if (_token == null) {
      return;
    }
    _token = null;
    notifyListeners();
  }
}
