import 'package:flutter/material.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_layout.dart';
import 'communities_screen.dart';
import 'home_screen.dart';
import 'my_hikes_screen.dart';
import 'profile_screen.dart';
import 'saved_hikes_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _goToHomeTab() {
    setState(() {
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final joinedCount = state.joinedHikeIds.length;
    final savedCount = state.savedHikeIds.length;
    final isWide = ResponsiveLayout.isWide(context);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    final pages = [
      HomeScreen(onNavigateTab: _onTabSelected),
      const CommunitiesScreen(),
      MyHikesScreen(onExploreTapped: _goToHomeTab),
      SavedHikesScreen(onExploreTapped: _goToHomeTab),
      const ProfileScreen(),
    ];

    final indexedContent = IndexedStack(
      index: _currentIndex,
      children: pages,
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppTheme.forestGreen,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(3, 0),
                  ),
                ],
              ),
              child: NavigationRail(
                selectedIndex: _currentIndex,
                onDestinationSelected: _onTabSelected,
                extended: isDesktop,
                minExtendedWidth: 224,
                backgroundColor: AppTheme.forestGreen,
                indicatorColor: AppTheme.forestGreenDark,
                selectedIconTheme:
                    const IconThemeData(color: Colors.white, size: 23),
                unselectedIconTheme: IconThemeData(
                  color: Colors.white.withValues(alpha: 0.72),
                  size: 22,
                ),
                selectedLabelTextStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                unselectedLabelTextStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
                leading: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isDesktop ? 16 : 8,
                    20,
                    isDesktop ? 16 : 8,
                    24,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.forestGreenDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.terrain_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 11),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'HikeMate',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Adventure Platform',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.68),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                destinations: [
                  const NavigationRailDestination(
                    icon: Icon(Icons.explore_outlined),
                    selectedIcon: Icon(Icons.explore_rounded),
                    label: Text('Home'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.groups_outlined),
                    selectedIcon: Icon(Icons.groups_rounded),
                    label: Text('Communities'),
                  ),
                  NavigationRailDestination(
                    icon: Badge(
                      isLabelVisible: joinedCount > 0,
                      label: Text(joinedCount.toString()),
                      backgroundColor: AppTheme.mintAccent,
                      child: const Icon(Icons.hiking_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: joinedCount > 0,
                      label: Text(joinedCount.toString()),
                      backgroundColor: AppTheme.mintAccent,
                      child: const Icon(Icons.hiking_rounded),
                    ),
                    label: const Text('My Hikes'),
                  ),
                  NavigationRailDestination(
                    icon: Badge(
                      isLabelVisible: savedCount > 0,
                      label: Text(savedCount.toString()),
                      backgroundColor: AppTheme.earthAmber,
                      child: const Icon(Icons.bookmark_outline_rounded),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: savedCount > 0,
                      label: Text(savedCount.toString()),
                      backgroundColor: AppTheme.earthAmber,
                      child: const Icon(Icons.bookmark_rounded),
                    ),
                    label: const Text('Saved'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: Text('Profile'),
                  ),
                ],
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppTheme.forestGreenDark,
            ),
            Expanded(child: indexedContent),
          ],
        ),
      );
    }

    return Scaffold(
      body: indexedContent,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Communities',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: joinedCount > 0,
              label: Text(joinedCount.toString()),
              backgroundColor: AppTheme.forestGreen,
              child: const Icon(Icons.hiking_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: joinedCount > 0,
              label: Text(joinedCount.toString()),
              backgroundColor: AppTheme.forestGreen,
              child: const Icon(Icons.hiking_rounded),
            ),
            label: 'My Hikes',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: savedCount > 0,
              label: Text(savedCount.toString()),
              backgroundColor: AppTheme.earthAmber,
              child: const Icon(Icons.bookmark_outline_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: savedCount > 0,
              label: Text(savedCount.toString()),
              backgroundColor: AppTheme.earthAmber,
              child: const Icon(Icons.bookmark_rounded),
            ),
            label: 'Saved',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
