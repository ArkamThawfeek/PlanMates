import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../viewmodels/plans_viewmodel.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/floating_pill_nav_bar.dart';

/// Hosts the five main tabs and the floating pill navigation bar.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  StatefulNavigationShell get shell => widget.shell;

  // ---------- Android back button ----------
  //
  // Tabs the user visited before the current one (most recent last).
  // The back button walks back through this list, and the app only closes
  // when the user presses back while already on Home (tab 0).
  final List<int> _tabHistory = [];

  // True while we are switching tab because of the back button, so that
  // switch is not added to the history again.
  bool _goingBack = false;

  static const _homeIndex = 0;

  @override
  void didUpdateWidget(MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = oldWidget.shell.currentIndex;
    final newIndex = shell.currentIndex;
    if (oldIndex == newIndex) return;

    if (_goingBack) {
      _goingBack = false;
    } else {
      // Normal tab change (nav bar, "See all", menu...): remember where we were.
      _tabHistory.remove(oldIndex); // keep each tab only once
      _tabHistory.add(oldIndex);
    }

    // Back on Home: the next back press should close the app.
    if (newIndex == _homeIndex) _tabHistory.clear();
  }

  /// Called when back is pressed on any tab other than Home.
  void _goToPreviousTab() {
    // Drop entries that point at the tab we are already on.
    while (_tabHistory.isNotEmpty && _tabHistory.last == shell.currentIndex) {
      _tabHistory.removeLast();
    }
    final previous = _tabHistory.isNotEmpty
        ? _tabHistory.removeLast()
        : _homeIndex;
    _goingBack = true;
    shell.goBranch(previous);
  }

  @override
  void initState() {
    super.initState();
    // Decode the covers of the user's plans as soon as they are known, so the
    // poster cards and thumbnails on Home / My Plans appear without a flash.
    ref.listenManual(myPlansProvider, (_, next) {
      final plans = next.value;
      if (plans == null) return;
      // After the frame: precacheImage reads MediaQuery from the context.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) precacheCovers(context, plans);
      });
    }, fireImmediately: true);
  }

  static const _items = [
    PillNavItem(icon: LucideIcons.house, label: 'Home'),
    PillNavItem(icon: LucideIcons.compass, label: 'Explore'),
    PillNavItem(icon: LucideIcons.plus, label: 'Create'),
    PillNavItem(icon: LucideIcons.calendarDays, label: 'Plans'),
    PillNavItem(icon: LucideIcons.user, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    // Only allow the system to close the app when we are on Home.
    // On any other tab, back goes to the previous tab instead.
    return PopScope(
      canPop: shell.currentIndex == _homeIndex,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToPreviousTab();
      },
      child: _buildScaffold(keyboardOpen),
    );
  }

  Widget _buildScaffold(bool keyboardOpen) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: shell),
          if (!keyboardOpen)
            Positioned(
              left: 20,
              right: 20,
              bottom: 20 + MediaQuery.paddingOf(context).bottom,
              child: Center(
                child: FloatingPillNavBar(
                  items: _items,
                  currentIndex: shell.currentIndex,
                  onTap: (i) => shell.goBranch(
                    i,
                    initialLocation: i == shell.currentIndex,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
