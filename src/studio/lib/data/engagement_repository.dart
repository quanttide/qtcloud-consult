import '../domain/engagement.dart';

/// 咨询问题 / 实施 / 反馈的仓储 Port。
///
/// 数据面目前还没有这个资源；接口先定下来，接 provider 时换实现即可。
abstract interface class EngagementRepository {
  /// 列出全部咨询问题。
  Future<List<ConsultationQuestion>> list();
}

/// 空实现：数据面还没有 engagements 资源，先回空清单。
class InMemoryEngagementRepository implements EngagementRepository {
  /// 构造空仓储；可传入固定清单用于测试。
  const InMemoryEngagementRepository({
    this.questions = const <ConsultationQuestion>[],
  });

  /// 固定返回的问题清单。
  final List<ConsultationQuestion> questions;

  @override
  Future<List<ConsultationQuestion>> list() async => questions;
}
