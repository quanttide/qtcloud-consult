import 'package:quanttide_consult/quanttide_consult.dart';

import '../../services/provider_service.dart';

/// 方案名的校验。
String? validateSolutionName(String? value) =>
    (value ?? '').trim().isEmpty ? '方案名不能为空' : null;

/// 父方案校验：填了父方案时，方案名要以「父名-」开头。
String? validateSolutionParent(String? value, String name) {
  final parent = (value ?? '').trim();
  if (parent.isNotEmpty && !name.trim().startsWith('$parent-')) {
    return '子方案名要以「$parent-」开头';
  }
  return null;
}

/// 标题的校验。
String? validateSolutionTitle(String? value) =>
    (value ?? '').trim().isEmpty ? '标题不能为空' : null;

/// 保存失败是不是「别人先改过」的 412 冲突。
bool isPreconditionConflict(Object error) {
  if (error is RepositoryFailure) {
    final inner = error.repositoryError;
    return inner is RepositoryRejectedError && inner.status == 412;
  }
  return error is RepositoryRejectedError && error.status == 412;
}

/// 冲突后确认覆盖：有版本语义的客户端发无条件 PUT，其它仓储照常整条替换。
Future<Solution> forceUpdateSolution(
  SolutionRepository repository,
  String id,
  Solution edited,
) {
  if (repository is ProviderService) {
    return repository.update(id, edited, force: true);
  }
  return repository.update(id, edited);
}
