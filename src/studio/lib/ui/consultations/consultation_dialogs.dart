import 'package:flutter/material.dart';

import '../../domain/consultation.dart';

/// 直接答复弹窗：返回答复文本，取消为 null。
Future<String?> showReplyDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => const _ReplyDialog(),
  );
}

/// 提交交付物弹窗：返回交付物文本，取消为 null。
Future<String?> showDeliveryDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => const _DeliveryDialog(),
  );
}

/// 反馈效果弹窗：返回一次反馈，取消为 null。
Future<ConsultationFeedback?> showFeedbackDialog(
  BuildContext context, {
  required String hope,
}) {
  return showDialog<ConsultationFeedback>(
    context: context,
    builder: (context) => _FeedbackDialog(hope: hope),
  );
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
    return AlertDialog(
      title: const Text('直接答复'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('不关联方案，直接把建议答复给提问人；提交后进入待验证。'),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('reply-field'),
              controller: _text,
              maxLines: 4,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '建议怎么做？',
                hintText: '写清建议步骤，提问人会照着验证',
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? '请填写答复' : null,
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
    return AlertDialog(
      title: const Text('提交交付物'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('delivery-field'),
              controller: _text,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '成果说明或资料链接',
                hintText: '写明提问人可以试用什么',
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? '请填写交付物' : null,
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
    return AlertDialog(
      title: const Text('反馈效果'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('原目标　${widget.hope}'),
              const SizedBox(height: 12),
              DropdownButtonFormField<FeedbackResult>(
                key: const Key('feedback-result-dropdown'),
                initialValue: _result,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '问题解决了吗？'),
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
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('feedback-note-field'),
                controller: _note,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '试用前后有什么变化？',
                  hintText: '具体说明哪里有帮助、还有什么卡点',
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? '请填写实际效果' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('feedback-proof-field'),
                controller: _proof,
                maxLines: 2,
                decoration: const InputDecoration(labelText: '验证记录或链接（选填）'),
              ),
              const SizedBox(height: 8),
              Text(
                '部分解决或未解决的问题会退回顾问继续调整。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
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
