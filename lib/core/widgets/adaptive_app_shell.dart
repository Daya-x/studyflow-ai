import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/responsive/window_size_class.dart';
import 'package:studyflow_ai/core/widgets/deeplink_branding.dart';
import 'package:studyflow_ai/features/onboarding/presentation/widgets/first_login_guide.dart';

/// Adapts primary navigation to compact, medium, and expanded windows.
class AdaptiveAppShell extends StatelessWidget {
  /// Creates the responsive application shell.
  const AdaptiveAppShell({
    required this.currentLocation,
    required this.child,
    super.key,
  });

  /// Current absolute route path.
  final String currentLocation;

  /// Content supplied by the router.
  final Widget child;

  int get _selectedIndex {
    final index = AppRoutes.destinations.indexWhere(
      (destination) => currentLocation.startsWith(destination.path),
    );
    return index < 0 ? 0 : index;
  }

  void _navigate(BuildContext context, int index) {
    context.go(AppRoutes.destinations[index].path);
  }

  void _onMobileDestinationSelected(BuildContext context, int index) {
    if (index < _mobilePrimaryDestinationIndices.length) {
      _navigate(context, _mobilePrimaryDestinationIndices[index]);
      return;
    }
    _showMobileMoreSheet(context);
  }

  Future<void> _showMobileMoreSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => _MobileMoreDestinations(
        selectedIndex: _selectedIndex,
        onSelected: (destinationIndex) {
          Navigator.of(sheetContext).pop();
          _navigate(context, destinationIndex);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizeClass = WindowSizeClass.fromWidth(
      MediaQuery.sizeOf(context).width,
    );
    final compact = sizeClass == WindowSizeClass.compact;

    return FirstLoginGuideHost(
      child: Scaffold(
        body: compact
            ? child
            : Row(
                children: [
                  SafeArea(
                    right: false,
                    child: _StudyFlowRail(
                      selectedIndex: _selectedIndex,
                      extended: sizeClass == WindowSizeClass.expanded,
                      onDestinationSelected: (index) =>
                          _navigate(context, index),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: child),
                ],
              ),
        bottomNavigationBar: compact
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NavigationBar(
                    selectedIndex: _mobileSelectedIndex,
                    onDestinationSelected: (index) =>
                        _onMobileDestinationSelected(context, index),
                    destinations: [
                      for (final index in _mobilePrimaryDestinationIndices)
                        NavigationDestination(
                          key: ValueKey(
                            'mobileNav:${AppRoutes.destinations[index].path}',
                          ),
                          icon: Icon(AppRoutes.destinations[index].icon),
                          selectedIcon: Icon(
                            AppRoutes.destinations[index].selectedIcon,
                          ),
                          label: AppRoutes.destinations[index].label,
                        ),
                      const NavigationDestination(
                        key: ValueKey('mobileNav:more'),
                        icon: Icon(Icons.more_horiz_rounded),
                        selectedIcon: Icon(Icons.more_rounded),
                        label: 'More',
                      ),
                    ],
                  ),
                  const SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.only(top: 4, bottom: 6),
                      child: PoweredByDeepLink(),
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  static const _mobilePrimaryDestinationIndices = <int>[0, 1, 2];

  int get _mobileSelectedIndex {
    final primaryIndex = _mobilePrimaryDestinationIndices.indexOf(
      _selectedIndex,
    );
    return primaryIndex < 0
        ? _mobilePrimaryDestinationIndices.length
        : primaryIndex;
  }
}

class _MobileMoreDestinations extends StatelessWidget {
  const _MobileMoreDestinations({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final remainingIndices = [
      for (var index = 0; index < AppRoutes.destinations.length; index++)
        if (!AdaptiveAppShell._mobilePrimaryDestinationIndices.contains(index))
          index,
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 560),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              'More',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              children: [
                for (final index in remainingIndices)
                  ListTile(
                    key: ValueKey(
                      'mobileMore:${AppRoutes.destinations[index].path}',
                    ),
                    leading: Icon(
                      index == selectedIndex
                          ? AppRoutes.destinations[index].selectedIcon
                          : AppRoutes.destinations[index].icon,
                    ),
                    title: Text(AppRoutes.destinations[index].label),
                    subtitle: Text(
                      AppRoutes.destinations[index].description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: index == selectedIndex,
                    trailing: const Icon(Icons.chevron_right_rounded),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onTap: () => onSelected(index),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyFlowRail extends StatelessWidget {
  const _StudyFlowRail({
    required this.selectedIndex,
    required this.extended,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: NavigationRail(
            selectedIndex: selectedIndex,
            extended: extended,
            minExtendedWidth: 224,
            groupAlignment: -0.7,
            onDestinationSelected: onDestinationSelected,
            leading: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                  if (extended) ...[
                    const SizedBox(width: 12),
                    Text(
                      'StudyFlow AI',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ],
              ),
            ),
            destinations: [
              for (final destination in AppRoutes.destinations)
                NavigationRailDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: Text(destination.label),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(10, 4, 10, extended ? 14 : 10),
          child: PoweredByDeepLink(compact: !extended),
        ),
      ],
    );
  }
}
