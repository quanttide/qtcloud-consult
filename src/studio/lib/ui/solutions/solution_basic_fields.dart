import 'package:flutter/material.dart';

import '../common/studio_form_field.dart';
import 'solution_form_rules.dart';

/// 编辑表单的基本信息区：方案名、父方案、标题、摘要四个字段。
///
/// 字段键与校验都收在这里，编辑页只负责把它们放进表单。
class SolutionBasicFields extends StatelessWidget {
  /// 构造基本信息区。
  const SolutionBasicFields({
    super.key,
    required this.name,
    required this.parent,
    required this.title,
    required this.description,
  });

  /// 方案名输入。
  final TextEditingController name;

  /// 父方案输入。
  final TextEditingController parent;

  /// 标题输入。
  final TextEditingController title;

  /// 摘要输入。
  final TextEditingController description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudioFormField(
          label: '方案名',
          child: TextFormField(
            key: const Key('solution-name-field'),
            controller: name,
            decoration: const InputDecoration(),
            textInputAction: TextInputAction.next,
            validator: validateSolutionName,
          ),
        ),
        const SizedBox(height: 16),
        StudioFormField(
          label: '父方案',
          child: TextFormField(
            key: const Key('solution-parent-field'),
            controller: parent,
            decoration: const InputDecoration(
              helperText: '可选；子方案名要以父方案名加 - 开头',
              helperMaxLines: 2,
            ),
            textInputAction: TextInputAction.next,
            validator: (value) => validateSolutionParent(value, name.text),
          ),
        ),
        const SizedBox(height: 16),
        StudioFormField(
          label: '标题',
          child: TextFormField(
            key: const Key('solution-title-field'),
            controller: title,
            decoration: const InputDecoration(),
            textInputAction: TextInputAction.next,
            validator: validateSolutionTitle,
          ),
        ),
        const SizedBox(height: 16),
        StudioFormField(
          label: '摘要',
          child: TextFormField(
            key: const Key('solution-description-field'),
            controller: description,
            decoration: const InputDecoration(),
            maxLines: 2,
            textInputAction: TextInputAction.next,
          ),
        ),
      ],
    );
  }
}
