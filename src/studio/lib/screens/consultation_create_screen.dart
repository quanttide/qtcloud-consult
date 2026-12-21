import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/consultation.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../ui/common/studio_form_field.dart';

/// 提出问题：登记一条新的咨询单，默认进入待响应。
///
/// 从方案详情进来时可带 [initialSolution]：选一份意向方案，顾问响应时可直接沿用。
class ConsultationCreateScreen extends StatefulWidget {
  /// 构造提问页。
  const ConsultationCreateScreen({
    super.key,
    required this.consultations,
    required this.solutions,
    this.initialSolution,
    this.owner = '',
  });

  /// 咨询清单 controller。
  final ConsultationsController consultations;

  /// 方案清单 controller：意向方案下拉用。
  final SolutionsController solutions;

  /// 预选的意向方案名；没有为空。
  final String? initialSolution;

  /// 当前登录身份名，写入咨询单的 `owner`。
  final String owner;

  @override
  State<ConsultationCreateScreen> createState() =>
      _ConsultationCreateScreenState();
}

class _ConsultationCreateScreenState extends State<ConsultationCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _question = TextEditingController();
  final _hope = TextEditingController();
  final _background = TextEditingController();
  bool _urgent = false;
  late String _solution = widget.initialSolution ?? '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(widget.solutions.ensureLoaded());
  }

  @override
  void dispose() {
    _question.dispose();
    _hope.dispose();
    _background.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await widget.consultations.create(
        Consultation(
          id: '',
          question: _question.text.trim(),
          hope: _hope.text.trim(),
          background: _background.text.trim(),
          owner: widget.owner,
          urgent: _urgent,
          solution: _solution.trim(),
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(created);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('提出问题'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const Key('consultation-create-submit'),
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? '提交中…' : '提交问题'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Form(
              key: _formKey,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StudioFormField(
                        label: '你在做什么，卡在哪里？',
                        child: TextFormField(
                          key: const Key('consultation-question-field'),
                          controller: _question,
                          minLines: 3,
                          maxLines: 6,
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: '例如，工作安排散在邮件里，新秘书不知道先做什么',
                          ),
                          validator: (value) =>
                              (value ?? '').trim().isEmpty ? '请填写问题' : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      StudioFormField(
                        label: '希望有什么改善？',
                        child: TextFormField(
                          key: const Key('consultation-hope-field'),
                          controller: _hope,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: '例如，打开清单就知道今天要跟进谁',
                          ),
                          validator: (value) =>
                              (value ?? '').trim().isEmpty ? '请填写期望' : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      StudioFormField(
                        label: '补充背景或资料链接（选填）',
                        child: TextFormField(
                          key: const Key('consultation-background-field'),
                          controller: _background,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: '已尝试过什么？',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        key: const Key('consultation-urgent-checkbox'),
                        value: _urgent,
                        onChanged: (value) =>
                            setState(() => _urgent = value ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        title: const Text('已阻塞当前工作'),
                      ),
                      const SizedBox(height: 8),
                      StudioFormField(
                        label: '意向方案（选填）',
                        child: AnimatedBuilder(
                          animation: widget.solutions,
                          builder: (context, _) {
                            final options = widget.solutions.items;
                            final names = [
                              for (final option in options) option.name,
                            ];
                            final value =
                                _solution.isNotEmpty &&
                                    names.contains(_solution)
                                ? _solution
                                : '';
                            return DropdownButtonFormField<String>(
                              key: const Key('consultation-intent-dropdown'),
                              initialValue: value,
                              isExpanded: true,
                              decoration: const InputDecoration(),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('不指定'),
                                ),
                                for (final option in options)
                                  DropdownMenuItem(
                                    value: option.name,
                                    child: Text(
                                      option.title.isEmpty
                                          ? option.name
                                          : option.title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (selected) =>
                                  setState(() => _solution = selected ?? ''),
                            );
                          },
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
