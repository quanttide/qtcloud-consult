import 'package:flutter/material.dart';

import '../screens/consultation_list_screen.dart';
import '../screens/engagement_list_screen.dart';
import '../screens/solution_list_screen.dart';
import '../state/consultations_controller.dart';
import '../state/solutions_controller.dart';

/// Studio 导航分区：咨询、方案、实施。
enum StudioDestination { consultations, solutions, engagements }

/// 登录后的 Studio 外壳：宽屏侧边导航，窄屏底部导航。
///
/// 咨询与实施共用同一个 [ConsultationsController]；方案用 [SolutionsController]。
/// controller 由外壳外层持有，切走再切回不重新拉取。
class HomeScreen extends StatefulWidget {
  /// 构造外壳。
  const HomeScreen({
    super.key,
    required this.solutions,
    required this.consultations,
    this.owner = '',
  });

  /// 方案清单 controller。
  final SolutionsController solutions;

  /// 咨询清单 controller。
  final ConsultationsController consultations;

  /// 当前登录身份名：提问时写入 `owner`，咨询页按它筛「我的」。
  final String owner;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StudioDestination _destination = StudioDestination.solutions;

  static const double _wideBreakpoint = 840;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _wideBreakpoint;
        final page = switch (_destination) {
          StudioDestination.consultations => ConsultationListScreen(
            controller: widget.consultations,
            solutions: widget.solutions,
            owner: widget.owner,
          ),
          StudioDestination.solutions => SolutionListScreen(
            controller: widget.solutions,
            consultations: widget.consultations,
            owner: widget.owner,
          ),
          StudioDestination.engagements => EngagementListScreen(
            controller: widget.consultations,
            solutions: widget.solutions,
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
                icon: Icon(Icons.forum_outlined),
                selectedIcon: Icon(Icons.forum),
                label: '咨询',
              ),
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
            StudioDestination.consultations,
            Icons.forum_outlined,
            '咨询',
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
