import '../data/consultation_repository.dart';
import '../domain/consultation.dart';
import 'async_controller.dart';

/// 咨询清单的 controller：咨询页与实施页共用一份数据。
class ConsultationsController extends AsyncController<List<Consultation>> {
  /// 构造 controller。
  ConsultationsController({required this.repository});

  /// 咨询仓储 Port。
  final ConsultationRepository repository;

  @override
  Future<List<Consultation>> load() => repository.list();

  /// 当前清单；还没加载时为空。
  List<Consultation> get items => state.data ?? const <Consultation>[];

  /// 有关联方案、进入实施的咨询。
  List<Consultation> get engagements => [
    for (final item in items)
      if (item.hasSolution) item,
  ];
}
