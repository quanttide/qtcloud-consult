import '../data/engagement_repository.dart';
import '../domain/engagement.dart';
import 'async_controller.dart';

/// 咨询问题清单的 controller；数据面接入前由空仓储喂空清单。
class EngagementsController
    extends AsyncController<List<ConsultationQuestion>> {
  /// 构造 controller。
  EngagementsController({required this.repository});

  /// 咨询问题仓储 Port。
  final EngagementRepository repository;

  @override
  Future<List<ConsultationQuestion>> load() => repository.list();
}
