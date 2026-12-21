import 'package:flutter/material.dart';

import '../data/engagement_repository.dart';
import '../screens/engagement_list_screen.dart';
import '../screens/solution_list_screen.dart';
import '../state/engagements_controller.dart';
import '../state/solutions_controller.dart';

/// Studio 导航分区：方案台账与实施台账。
enum StudioDestination { solutions, engagements }

/// 登录后的 Studio 外壳：宽屏侧边导航，窄屏底部导航，切换方案与实施。
///
/// 清单 controller 由外壳持有：切走再切回时直接复用同一份缓存，
/// 不会因为页面重建而重新拉取清单。
class HomeScreen extends StatefulWidget {
  /// 构造外壳。
  const HomeScreen({super.key, required this.solutions});

  /// 方案清单 controller。
  final SolutionsController solutions;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StudioDestination _destination = StudioDestination.solutions;

  // 数据面还没有 engagements 资源，先接空仓储；接口与页面已就位。
  late final EngagementsController _engagements = EngagementsController(
    repository: const InMemoryEngagementRepository(),
  );

  static const double _wideBreakpoint = 840;

  @override
  void dispose() {
    _engagements.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _wideBreakpoint;
        final page = switch (_destination) {
          StudioDestination.solutions => SolutionListScreen(
            controller: widget.solutions,
          ),
          StudioDestination.engagements => EngagementListScreen(
            controller: _engagements,
          ),
        };
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 220,
                  child: _SideNav(
                    destination: _destination,
                    onSelected: _select,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: page),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('量潮咨询云 Studio')),
          body: page,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _destination.index,
            onDestinationSelected: (index) =>
                _select(StudioDestination.values[index]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book),
                label: '方案',
              ),
              NavigationDestination(
                icon: Icon(Icons.assignment_outlined),
                selectedIcon: Icon(Icons.assignment),
                label: '实施',
              ),
            ],
          ),
        );
      },
    );
  }

  void _select(StudioDestination destination) {
    setState(() => _destination = destination);
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({required this.destination, required this.onSelected});

  final StudioDestination destination;
  final ValueChanged<StudioDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Row(
              children: [
                Icon(Icons.layers_outlined, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '量潮咨询云 Studio',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _navItem(
            context,
            StudioDestination.solutions,
            Icons.menu_book_outlined,
            '方案',
          ),
          _navItem(
            context,
            StudioDestination.engagements,
            Icons.assignment_outlined,
            '实施',
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    StudioDestination item,
    IconData icon,
    String label,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        selected: destination == item,
        selectedTileColor: scheme.secondaryContainer,
        selectedColor: scheme.onSecondaryContainer,
        leading: Icon(icon, size: 20),
        title: Text(label),
        onTap: () => onSelected(item),
      ),
    );
  }
}
