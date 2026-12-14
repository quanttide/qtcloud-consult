import 'package:flutter/material.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../widgets/section_card.dart';

/// 方案编辑表单：与详情页同序分区，整条保存基本信息与正文。
class SolutionEditScreen extends StatefulWidget {
  /// 构造编辑页。
  const SolutionEditScreen({
    super.key,
    required this.solution,
    required this.repository,
  });

  /// 要编辑的方案。
  final Solution solution;

  /// 方案仓储 Port。
  final SolutionRepository repository;

  @override
  State<SolutionEditScreen> createState() => _SolutionEditScreenState();
}

class _SolutionEditScreenState extends State<SolutionEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _parent;
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _content;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.solution.name);
    _parent = TextEditingController(text: widget.solution.parent ?? '');
    _title = TextEditingController(text: widget.solution.title);
    _description = TextEditingController(text: widget.solution.description);
    _content = TextEditingController(text: widget.solution.content);
  }

  @override
  void dispose() {
    _name.dispose();
    _parent.dispose();
    _title.dispose();
    _description.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final parent = _parent.text.trim();
      final edited = Solution(
        id: widget.solution.id,
        name: _name.text.trim(),
        parent: parent.isEmpty ? null : parent,
        title: _title.text.trim(),
        description: _description.text.trim(),
        content: _content.text,
      );
      final saved = await update(widget.repository, widget.solution.id, edited);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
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
      appBar: AppBar(title: const Text('编辑方案')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: '基本信息',
                    child: Column(
                      children: [
                        TextFormField(
                          key: const Key('solution-name-field'),
                          controller: _name,
                          decoration: const InputDecoration(labelText: '方案名'),
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              (value ?? '').trim().isEmpty ? '方案名不能为空' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('solution-parent-field'),
                          controller: _parent,
                          decoration: const InputDecoration(
                            labelText: '父方案',
                            helperText: '可选；子方案名要以父方案名加 - 开头',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final parent = (value ?? '').trim();
                            final name = _name.text.trim();
                            if (parent.isNotEmpty &&
                                !name.startsWith('$parent-')) {
                              return '子方案名要以「$parent-」开头';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('solution-title-field'),
                          controller: _title,
                          decoration: const InputDecoration(labelText: '标题'),
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              (value ?? '').trim().isEmpty ? '标题不能为空' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('solution-description-field'),
                          controller: _description,
                          decoration: const InputDecoration(labelText: '摘要'),
                          maxLines: 2,
                          textInputAction: TextInputAction.next,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionCard(
                    title: '正文',
                    child: TextFormField(
                      key: const Key('solution-content-field'),
                      controller: _content,
                      decoration: const InputDecoration(
                        hintText: 'Markdown 正文',
                        border: InputBorder.none,
                      ),
                      minLines: 12,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      validator: (value) =>
                          (value ?? '').trim().isEmpty ? '正文不能为空' : null,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_busy ? '保存中…' : '保存'),
          ),
        ),
      ),
    );
  }
}
