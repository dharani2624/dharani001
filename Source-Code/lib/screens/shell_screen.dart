import 'package:material_ui/material_ui.dart';
import '../providers/urbania_controller.dart';
import '../widgets/urbania_sidebar.dart';
import 'home_screen.dart';
import 'procedures_screen.dart';
import 'quiz_screen.dart';
import 'reference_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'slas_fees_screen.dart';
import 'templates_screen.dart';

class ShellScreen extends StatefulWidget {
  final UrbaniaController controller;

  const ShellScreen({super.key, required this.controller});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _desktopSidebarOpen = true;

  static const double _desktopBreakpoint = 900;

  void _handleMenuPressed(bool isDesktop) {
    if (isDesktop) {
      setState(() => _desktopSidebarOpen = !_desktopSidebarOpen);
    } else {
      _scaffoldKey.currentState?.openDrawer();
    }
  }

  void _selectTab(int index, bool isDesktop) {
    widget.controller.setTab(index);
    if (!isDesktop && (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmLogout(bool isDesktop) async {
    if (!isDesktop && (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.of(context).pop();
    }

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text(
          'You will be signed out of this demo session and returned to the Login screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await widget.controller.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        void menuAction() => _handleMenuPressed(isDesktop);

        final screens = [
          HomeScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          ProceduresScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          QuizScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          TemplatesScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          SlasFeesScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          ReferenceScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          SavedScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
          SettingsScreen(
            controller: widget.controller,
            onMenuPressed: menuAction,
          ),
        ];

        final content = IndexedStack(
          index: widget.controller.selectedTabIndex.clamp(0, screens.length - 1),
          children: screens,
        );

        return Scaffold(
          key: _scaffoldKey,
          drawerEnableOpenDragGesture: !isDesktop,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 280,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      right: Radius.circular(20),
                    ),
                  ),
                  child: UrbaniaSidebar(
                    controller: widget.controller,
                    onSelectTab: (i) => _selectTab(i, false),
                    onLogout: () => _confirmLogout(false),
                  ),
                ),
          body: isDesktop
              ? Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: _desktopSidebarOpen ? 272 : 0,
                      clipBehavior: Clip.hardEdge,
                      decoration: const BoxDecoration(),
                      child: OverflowBox(
                        minWidth: 272,
                        maxWidth: 272,
                        alignment: Alignment.topLeft,
                        child: UrbaniaSidebar(
                          controller: widget.controller,
                          showBorder: true,
                          onSelectTab: (i) => _selectTab(i, true),
                          onLogout: () => _confirmLogout(true),
                        ),
                      ),
                    ),
                    Expanded(child: content),
                  ],
                )
              : content,
        );
      },
    );
  }
}
