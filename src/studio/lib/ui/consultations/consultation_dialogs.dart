import 'package:flutter/material.dart';

import '../../domain/consultation.dart';
import '../common/studio_dialog.dart';
import '../common/studio_form_field.dart';
import '../studio_theme.dart';

/// 直接答复弹窗：返回答复文本，取消为 null。
Future<String?> showReplyDialog(BuildContext context) {
  return showStudioDialog<String>(
    context,
    builder: (context) => const _ReplyDialog(),
  );
}

/// 提交交付物弹窗：返回交付物文本，取消为 null。
Future<String?> showDeliveryDialog(BuildContext context) {
  return showStudioDialog<String>(
    context,
    builder: (context) => const _DeliveryDialog(),
  );
}

/// 编辑或确认实施清单弹窗：一行一步，取消为 null。
Future<List<String>?> showStepsDialog(
  BuildContext context, {
  required List<String> initialSteps,
  String title = '编辑实施清单',
  String confirmLabel = '保存实施清单',
}) {
  return showStudioDialog<List<String>>(
    context,
    builder: (context) => _StepsDialog(
      initialSteps: initialSteps,
      title: title,
      confirmLabel: confirmLabel,
    ),
  );
}

/// 反馈效果弹窗：返回一次反馈，取消为 null。
Future<ConsultationFeedback?> showFeedbackDialog(
  BuildContext context, {
  required String hope,
}) {
  return showStudioDialog<ConsultationFeedback>(
    context,
    builder: (context) => _FeedbackDialog(hope: hope),
  );
}

class _StepsDialog extends StatefulWidget {
  const _StepsDialog({
    required this.initialSteps,
    required this.title,
    required this.confirmLabel,
  });

  final List<String> initialSteps;
  final String title;
  final String confirmLabel;

  @override
  State<_StepsDialog> createState() => _StepsDialogState();
}

class _StepsDialogState extends State<_StepsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _text = TextEditingController(
    text: widget.initialSteps.join('\n'),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final steps = [
      for (final line in _text.text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    Navigator.of(context).pop(steps);
  }

  @override
  Widget build(BuildContext context) {
    return StudioDialog(
      title: widget.title,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '按这条问题裁剪成具体动作，一行一步；勾选时按这些步骤核对。',
              style: TextStyle(color: StudioColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            StudioFormField(
              label: '实施步骤',
              child: TextFormField(
                key: const Key('consultation-steps-field'),
                controller: _text,
                minLines: 4,
                maxLines: 8,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '例如：列出秘书处负责的事项，写明交付物与资料入口',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const Key('consultation-steps-confirm'),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ReplyDialog extends StatefulWidget {
  const _ReplyDialog();

  @override
  State<_ReplyDialog> createState() => _ReplyDialogState();
}

class _ReplyDialogState extends State<_ReplyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return StudioDialog(
      title: '直接答复',
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '不关联方案，直接把建议答复给提问人；提交后进入待验证。',
              style: TextStyle(color: StudioColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            StudioFormField(
              label: '建议怎么做？',
              child: TextFormField(
                key: const Key('reply-field'),
                controller: _text,
                maxLines: 4,
                autofocus: true,
                decoration: const InputDecoration(hintText: '写清建议步骤，提问人会照着验证'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? '请填写答复' : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('请提问人验证')),
      ],
    );
  }
}

class _DeliveryDialog extends StatefulWidget {
  const _DeliveryDialog();

  @override
  State<_DeliveryDialog> createState() => _DeliveryDialogState();
}

class _DeliveryDialogState extends State<_DeliveryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return StudioDialog(
      title: '提交交付物',
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudioFormField(
              label: '成果说明或资料链接',
              child: TextFormField(
                key: const Key('delivery-field'),
                controller: _text,
                maxLines: 3,
                autofocus: true,
                decoration: const InputDecoration(hintText: '写明提问人可以试用什么'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? '请填写交付物' : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('提交验证')),
      ],
    );
  }
}

class _FeedbackDialog extends StatefulWidget {
  const _FeedbackDialog({required this.hope});

  final String hope;

  @override
  State<_FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<_FeedbackDialog> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _proof = TextEditingController();
  FeedbackResult _result = FeedbackResult.resolved;

  @override
  void dispose() {
    _note.dispose();
    _proof.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(
      ConsultationFeedback(
        result: _result.wire,
        note: _note.text.trim(),
        proof: _proof.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StudioDialog(
      title: '反馈效果',
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '原目标　${widget.hope}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: StudioColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            StudioFormField(
              label: '问题解决了吗？',
              child: DropdownButtonFormField<FeedbackResult>(
                key: const Key('feedback-result-dropdown'),
                initialValue: _result,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: [
                  for (final result in FeedbackResult.values)
                    DropdownMenuItem(value: result, child: Text(result.label)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _result = value);
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            StudioFormField(
              label: '试用前后有什么变化？',
              child: TextFormField(
                key: const Key('feedback-note-field'),
                controller: _note,
                maxLines: 4,
                decoration: const InputDecoration(hintText: '具体说明哪里有帮助、还有什么卡点'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? '请填写实际效果' : null,
              ),
            ),
            const SizedBox(height: 16),
            StudioFormField(
              label: '验证记录或链接（选填）',
              child: TextFormField(
                key: const Key('feedback-proof-field'),
                controller: _proof,
                maxLines: 2,
                decoration: const InputDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            Text('部分解决或未解决的问题会退回顾问继续调整。', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('提交反馈')),
      ],
    );
  }
}
