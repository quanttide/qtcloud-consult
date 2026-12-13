import 'package:flutter/material.dart';

import 'app.dart';

/// provider 基址由构建参数给定；缺省为空，页面提示怎么配，不静默白屏。
const String _providerUrl = String.fromEnvironment('QTCLOUD_CONSULT_PROVIDER_URL');

void main() {
  runApp(const StudioApp(providerUrl: _providerUrl));
}
