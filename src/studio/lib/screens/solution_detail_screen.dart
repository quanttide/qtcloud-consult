import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:quanttide_consult/quanttide_consult.dart';

import '../core/studio_routes.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';
import '../widgets/section_card.dart';

/// 方案详情：基本信息与正文分区展示，字段可一键复制，可进编辑表单。
class SolutionDetailScreen extends StatefulWidget {
  /// 构造详情页。
  const SolutionDetailScreen({
    super.key,
    required this.solution,
    required this.repository,
    this.onUpdated,
    this.consultations,
    this.solutions,
    this.owner = '',
  });

  /// 要展示的方案。
  final Solution solution;

  /// 方案仓储 Port。
  final SolutionRepository repository;

  /// 拿到更新后的方案时回调：清单页据此只替换一条，不整表重拉。
  final ValueChanged<Solution>? onUpdated;

  /// 咨询清单 controller：提供「用此方案发起咨询」入口。
  final ConsultationsController? consultations;

  /// 方案清单 controller：发起咨询时选意向方案用。
  final SolutionsController? solutions;

  /// 当前登录身份名：发起咨询时写入 `owner`。
  final String owner;

  @override
  State<SolutionDetailScreen> createState() => _SolutionDetailScreenState();
}

class _SolutionDetailScreenState extends State<SolutionDetailScreen> {
  late Solution _solution;

  @override
  void initState() {
    super.initState();
    _solution = widget.solution;
    // 进详情先取一次最新：既拿到当前版本（ETag），也避免拿着清单里的旧内容编辑。
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final latest = await widget.repository.get(_solution.id);
      if (latest != null && mounted) {
        setState(() => _solution = latest);
        widget.onUpdated?.call(latest);
      }
    } catch (_) {
      // 取最新失败不影响看手里这份；保存时数据面还会再判一次。
    }
  }

  Future<void> _edit() async {
    final updated = await StudioRoutes.openSolutionEdit(
      context,
      solution: _solution,
      repository: widget.repository,
    );
    if (!mounted) {
      return;
    }
    if (updated == null) {
      // 可能只是返回，也可能是冲突后选择载入远端最新：统一刷新一次。
      await _refresh();
      return;
    }
    setState(() => _solution = updated);
    widget.onUpdated?.call(updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已保存')));
  }

  Future<void> _startConsultation() async {
    final consultations = widget.consultations;
    final solutions = widget.solutions;
    if (consultations == null || solutions == null) {
      return;
    }
    final created = await StudioRoutes.openConsultationCreate(
      context,
      consultations: consultations,
      solutions: solutions,
      initialSolution: _solution.name,
      owner: widget.owner,
    );
    if (created == null || !mounted) {
      return;
    }
    await StudioRoutes.openConsultationDetail(
      context,
      consultation: created,
      consultations: consultations,
      solutions: solutions,
    );
  }

  Future<void> _copy(String label, String text) async {
    if (text.trim().isEmpty) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('已复制$label')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final solution = _solution;
    return Scaffold(
      appBar: AppBar(
        title: const Text('方案详情'),
        actions: [
          IconButton(
            onPressed: solution.content.trim().isEmpty
                ? null
                : () => _copy('正文', solution.content),
            tooltip: '复制正文',
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            onPressed: _edit,
            tooltip: '编辑方案',
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              SectionCard(
                title: '基本信息',
                child: Column(
                  children: [
                    _FieldRow(
                      label: '方案名',
                      value: solution.name,
                      onCopy: () => _copy('方案名', solution.name),
                    ),
                    const Divider(height: 24),
                    _FieldRow(
                      label: '父方案',
                      value: solution.parent ?? '',
                      onCopy: () => _copy('父方案', solution.parent ?? ''),
                    ),
                    const Divider(height: 24),
                    _FieldRow(
                      label: '标题',
                      value: solution.title,
                      onCopy: () => _copy('标题', solution.title),
                    ),
                    const Divider(height: 24),
                    _FieldRow(
                      label: '摘要',
                      value: solution.description,
                      onCopy: () => _copy('摘要', solution.description),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SectionCard(
                title: '正文',
                trailing: solution.content.trim().isEmpty
                    ? null
                    : TextButton.icon(
                        onPressed: () => _copy('正文', solution.content),
                        icon: const Icon(Icons.copy_outlined, size: 18),
                        label: const Text('复制正文'),
                      ),
                child: solution.content.isEmpty
                    ? Text(
                        '正文为空。',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : MarkdownBody(
                        data: solution.content,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet.fromTheme(theme)
                            .copyWith(
                              p: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.7,
                              ),
                              h1: theme.textTheme.headlineMedium,
                              h2: theme.textTheme.titleLarge,
                              h3: theme.textTheme.titleMedium,
                              blockquoteDecoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                      ),
              ),
              if (widget.consultations != null && widget.solutions != null) ...[
                const SizedBox(height: 20),
                SectionCard(
                  title: '用这份方案解决问题',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('solution-start-consultation'),
                      onPressed: _startConsultation,
                      icon: const Icon(Icons.forum_outlined, size: 18),
                      label: const Text('用此方案发起咨询'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.value, this.onCopy});

  final String label;
  final String value;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final empty = value.trim().isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            empty ? '—' : value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: empty ? theme.colorScheme.onSurfaceVariant : null,
              height: 1.6,
            ),
          ),
        ),
        if (!empty && onCopy != null)
          IconButton(
            onPressed: onCopy,
            tooltip: '复制$label',
            icon: const Icon(Icons.copy_outlined, size: 18),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}
