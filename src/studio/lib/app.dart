import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'auth/session.dart';
import 'data/consultation_repository.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/provider_service.dart';
import 'state/consultations_controller.dart';
import 'state/session_controller.dart';
import 'state/solutions_controller.dart';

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
  final SessionController _session = SessionController();
  ProviderService? _provider;
  SolutionsController? _solutions;
  ConsultationsController? _consultations;

  @override
  void initState() {
    super.initState();
    _session.addListener(_syncRepository);
  }

  @override
  void dispose() {
    _session.removeListener(_syncRepository);
    _solutions?.dispose();
    _consultations?.dispose();
    _session.dispose();
    super.dispose();
  }

  /// 令牌变了才换仓库：仓库按登录态建一次并复用到退出，条件更新用的 ETag 不丢。
  void _syncRepository() {
    if (_session.token == null) {
      _solutions?.dispose();
      _consultations?.dispose();
      _provider = null;
      _solutions = null;
      _consultations = null;
      return;
    }
    if (_provider != null) {
      return;
    }
    final providerUrl = widget.providerUrl.trim();
    if (providerUrl.isEmpty) {
      return;
    }
    final provider = ProviderService(
      baseUrl: providerUrl,
      token: _session.token,
    );
    _provider = provider;
    _solutions = SolutionsController(repository: provider);
    _consultations = ConsultationsController(
      repository: HttpConsultationRepository(
        baseUrl: providerUrl,
        token: _session.token,
      ),
    );
  }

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
    return AnimatedBuilder(
      animation: _session,
      builder: (context, _) {
        if (!_session.signedIn) {
          return LoginScreen(
            auth: AuthClient(baseUrl: auth),
            onLoggedIn: (token, username) =>
                _session.signIn(token, name: username),
          );
        }
        final solutions = _solutions;
        final consultations = _consultations;
        if (solutions == null || consultations == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return HomeScreen(
          solutions: solutions,
          consultations: consultations,
          owner: _session.name,
        );
      },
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
