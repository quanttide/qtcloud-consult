import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../domain/consultation.dart';
import '../screens/consultation_create_screen.dart';
import '../screens/consultation_detail_screen.dart';
import '../screens/solution_content_edit_screen.dart';
import '../screens/solution_detail_screen.dart';
import '../screens/solution_edit_screen.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';

/// 页面跳转集中一处：屏不再各自拼 `MaterialPageRoute`，路由与参数只在这里定义。
///
/// 详情、编辑、正文编辑与咨询入口都从这里走；将来换命名路由或深链只改这一份。
class StudioRoutes {
  const StudioRoutes._();

  /// 进方案详情。
  static Future<void> openSolutionDetail(
    BuildContext context, {
    required Solution solution,
    required SolutionRepository repository,
    ValueChanged<Solution>? onUpdated,
    ConsultationsController? consultations,
    SolutionsController? solutions,
    String owner = '',
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SolutionDetailScreen(
          solution: solution,
          repository: repository,
          onUpdated: onUpdated,
          consultations: consultations,
          solutions: solutions,
          owner: owner,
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

  /// 进咨询详情。
  static Future<void> openConsultationDetail(
    BuildContext context, {
    required Consultation consultation,
    required ConsultationsController consultations,
    required SolutionsController solutions,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConsultationDetailScreen(
          consultation: consultation,
          consultations: consultations,
          solutions: solutions,
        ),
      ),
    );
  }

  /// 进提出问题表单；返回刚创建的咨询单，取消为 null。
  static Future<Consultation?> openConsultationCreate(
    BuildContext context, {
    required ConsultationsController consultations,
    required SolutionsController solutions,
    String? initialSolution,
    String owner = '',
  }) {
    return Navigator.of(context).push<Consultation>(
      MaterialPageRoute<Consultation>(
        builder: (_) => ConsultationCreateScreen(
          consultations: consultations,
          solutions: solutions,
          initialSolution: initialSolution,
          owner: owner,
        ),
      ),
    );
  }
}
