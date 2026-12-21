import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../screens/solution_content_edit_screen.dart';
import '../screens/solution_detail_screen.dart';
import '../screens/solution_edit_screen.dart';

/// 页面跳转集中一处：屏不再各自拼 `MaterialPageRoute`，路由与参数只在这里定义。
///
/// 详情、编辑、正文编辑三处入口都从这里走；将来换命名路由或深链只改这一份。
class StudioRoutes {
  const StudioRoutes._();

  /// 进方案详情。
  static Future<void> openSolutionDetail(
    BuildContext context, {
    required Solution solution,
    required SolutionRepository repository,
    ValueChanged<Solution>? onUpdated,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SolutionDetailScreen(
          solution: solution,
          repository: repository,
          onUpdated: onUpdated,
        ),
      ),
    );
  }

  /// 进方案编辑表单；返回保存后的方案，取消为 null。
  static Future<Solution?> openSolutionEdit(
    BuildContext context, {
    required Solution solution,
    required SolutionRepository repository,
  }) {
    return Navigator.of(context).push<Solution>(
      MaterialPageRoute<Solution>(
        builder: (_) =>
            SolutionEditScreen(solution: solution, repository: repository),
      ),
    );
  }

  /// 进正文整屏编辑；返回改好的正文，取消为 null。
  static Future<String?> openContentEdit(
    BuildContext context, {
    required String initialText,
  }) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => SolutionContentEditScreen(initialText: initialText),
      ),
    );
  }
}
