import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'auth/session.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/provider_service.dart';

/// 量潮咨询云 Studio 外壳：地址齐了先登录，登录后进方案台账；缺配置先提示怎么配。
class StudioApp extends StatefulWidget {
  /// 构造 Studio 外壳。
  const StudioApp({
    super.key,
    required this.providerUrl,
    required this.authUrl,
  });

  /// provider 基址；空串表示未配置。
  final String providerUrl;

  /// 身份云基址；空串表示未配置。台账要登录才出。
  final String authUrl;

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> {
  String? _token;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮咨询云 Studio',
      // 中文本地化：选区菜单、输入框长按菜单等系统自绘文字跟着变中文。
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF24563E),
        useMaterial3: true,
      ),
      home: _home(),
    );
  }

  Widget _home() {
    final provider = widget.providerUrl.trim();
    final auth = widget.authUrl.trim();
    if (provider.isEmpty || auth.isEmpty) {
      return const _NotConfigured();
    }
    if (_token == null) {
      return LoginScreen(
        auth: AuthClient(baseUrl: auth),
        onLoggedIn: (token) => setState(() => _token = token),
      );
    }
    return HomeScreen(
      service: ProviderService(baseUrl: provider, token: _token),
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
          '未配置地址：provider 与身份云都要给。\n\n'
          '运行时传入：\n'
          'flutter run -d chrome \\\n'
          '  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=https://<provider> \\\n'
          '  --dart-define=QTCLOUD_AUTH_BASE_URL=https://<auth>\n\n'
          'Web 构建同样用 --dart-define 注入。',
        ),
      ),
    );
  }
}
