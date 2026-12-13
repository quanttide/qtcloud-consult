import 'package:flutter/material.dart';

import 'screens/solution_list_screen.dart';
import 'services/provider_service.dart';

/// 量潮咨询云 Studio 外壳：provider 地址齐了就进方案台账，缺了先提示怎么配。
class StudioApp extends StatelessWidget {
  /// 构造 Studio 外壳。
  const StudioApp({super.key, required this.providerUrl});

  /// provider 基址；空串表示未配置。
  final String providerUrl;

  @override
  Widget build(BuildContext context) {
    final configured = providerUrl.trim().isNotEmpty;
    return MaterialApp(
      title: '量潮咨询云 Studio',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF24563E),
        useMaterial3: true,
      ),
      home: configured
          ? SolutionListScreen(service: ProviderService(baseUrl: providerUrl))
          : const _NotConfigured(),
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('量潮咨询云 Studio')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          '未配置 provider 地址。\n\n'
          '运行时传入：\n'
          'flutter run -d chrome \\\n'
          '  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=https://<provider>\n\n'
          'Web 构建同样用 --dart-define 注入。',
        ),
      ),
    );
  }
}
