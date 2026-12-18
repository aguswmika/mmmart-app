import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/glass_surface.dart';
import '../router.dart';

/// Signed-in frame: the current tab and the bottom navigation, the only glass
/// surface of the app (one [BackdropGroup]).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _scanIndex = 2;

  @override
  Widget build(BuildContext context) {
    return BackdropGroup(
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SafeArea(
            top: false,
            child: GlassSurface(
              blur: true,
              borderRadius: const BorderRadius.all(Radius.circular(28)),
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) {
                  // Scan opens full screen so the camera stops on leaving.
                  if (index == _scanIndex) {
                    context.push(AppRoutes.scan);
                    return;
                  }
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Beranda',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.inventory_2_outlined),
                    selectedIcon: Icon(Icons.inventory_2),
                    label: 'Stok',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.qr_code_scanner),
                    label: 'Scan',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
