import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'explore/explore_screen.dart';
import 'home/home_tab.dart';
import 'roadmap/roadmap_screen.dart';
import 'tabs/settings_screen.dart';

class MainNavContainer extends StatefulWidget {
  final int initialIndex;

  const MainNavContainer({
    super.key,
    this.initialIndex = 0, // Default to Home tab after login
  });

  @override
  State<MainNavContainer> createState() => _MainNavContainerState();
}

class _MainNavContainerState extends State<MainNavContainer> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onSelectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(
        onNavigateToExplore: () => _onSelectTab(1),
        onNavigateToRoadmap: () => _onSelectTab(2),
      ),
      const ExploreScreen(),
      const RoadmapScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.eclipse,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: AppTheme.eclipse,
          selectedItemColor: AppTheme.almond,
          unselectedItemColor: Colors.white.withValues(alpha: 0.5),
          selectedFontSize: 11,
          unselectedFontSize: 11,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.alt_route_outlined),
              activeIcon: Icon(Icons.alt_route_rounded),
              label: 'Roadmap',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
