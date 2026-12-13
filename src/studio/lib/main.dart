import 'package:flutter/material.dart';

import 'app.dart';

/// provider 基址与身份云基址都由构建参数给定；缺了页面提示怎么配，不静默白屏。
const String _providerUrl = String.fromEnvironment('QTCLOUD_CONSULT_PROVIDER_URL');
const String _authUrl = String.fromEnvironment('QTCLOUD_AUTH_BASE_URL');

void main() {
  runApp(const StudioApp(providerUrl: _providerUrl, authUrl: _authUrl));
}
