import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/featured_hike_card.dart';
import '../widgets/filter_chip_bar.dart';
import '../widgets/hike_card.dart';
import '../widgets/responsive_layout.dart';
import 'admin_dashboard_screen.dart';
import 'ai_hub_screen.dart';
import 'hike_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const HomeScreen({
    super.key,
    this.onNavigateTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openHikeDetails(Hike hike) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HikeDetailsScreen(hike: hike),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final filteredHikes = state.filteredHikes;
    final featuredHikes = state.featuredHikes;
    final isFiltering = state.searchQuery.isNotEmpty ||
        state.selectedDifficulty != null ||
        state.selectedActivityFilter != null;

    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_ai_fab',
        backgroundColor: AppTheme.forestGreen,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AiHubScreen()),
          );
        },
        icon: const Icon(Icons.auto_awesome_rounded, size: 19),
        label: const Text(
          'HikeMate AI',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ResponsiveContainer(
          maxWidth: 1180,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = ResponsiveLayout.gridColumnsFor(constraints.maxWidth);
              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
            // Top Welcome Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.sageGreen,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.nature_people_rounded, size: 14, color: AppTheme.forestGreen),
                                  SizedBox(width: 4),
                                  Text(
                                    'Pakistan Trails',
                                    style: TextStyle(
                                      color: AppTheme.forestGreenDark,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ready for your next\nadventure?',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            height: 1.15,
                            letterSpacing: -0.4,
                          ),
                        ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Admin & Profile Shortcuts
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Admin Dashboard',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AdminDashboardScreen(),
                              ),
                            );
                          },
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings_outlined,
                              size: 20,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            if (widget.onNavigateTab != null) {
                              widget.onNavigateTab!(4); // index 4 is Profile
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppTheme.forestGreen, width: 2),
                            ),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: AppTheme.forestGreen,
                              child: state.isAuthenticated
                                  ? Text(
                                      state.displayUserInitials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person_outline_rounded,
                                      color: Colors.white,
                                      size: 21,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Search Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => state.setSearchQuery(val),
                  decoration: InputDecoration(
                    hintText: 'Search Margalla, Fairy Meadows, Ratti Gali...',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.forestGreen),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              state.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),

            // Difficulty Filters Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FilterChipBar(
                  selectedDifficulty: state.selectedDifficulty,
                  onSelected: (diff) => state.setSelectedDifficulty(diff),
                ),
              ),
            ),

            // Activity Category Filter Strip
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: ActivityCategory.values.map((cat) {
                    final selected = state.selectedActivityFilter == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => state.setSelectedActivityFilter(
                          selected ? null : cat,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.sageGreen
                                : AppTheme.surfaceMuted,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.forestGreen
                                  : AppTheme.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 14,
                                color: selected
                                    ? AppTheme.forestGreenDark
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                cat.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppTheme.forestGreenDark
                                      : AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Featured Destinations (Show when not actively searching)
            if (!isFiltering && featuredHikes.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: const [
                            Icon(Icons.local_fire_department_rounded, size: 20, color: AppTheme.earthAmber),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Featured Destinations',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${featuredHikes.length} top picks',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 330,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 20, right: 6),
                    physics: const BouncingScrollPhysics(),
                    itemCount: featuredHikes.length,
                    itemBuilder: (context, index) {
                      final hike = featuredHikes[index];
                      return FeaturedHikeCard(
                        hike: hike,
                        onTap: () => _openHikeDetails(hike),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 18)),
            ],

            // Compact Communities Banner (when not actively filtering)
            if (!isFiltering)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (widget.onNavigateTab != null) {
                        widget.onNavigateTab!(1); // Communities tab
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.forestGreen,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.groups_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Join Hiking Communities',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${state.communities.length} active groups • Beginners, Camping, Photography & Women',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white70,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Section Header: Upcoming Hikes / Filter Results
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isFiltering ? 'Matching Trails' : 'Upcoming Hikes',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      '${filteredHikes.length} available',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // List of Hikes or Empty Search State
            if (filteredHikes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No trails found',
                  description:
                      'We could not find any hikes matching your current search or difficulty filter.',
                  buttonText: 'Reset Filters',
                  onButtonPressed: () {
                    _searchController.clear();
                    state.resetFilters();
                  },
                ),
              )
            else if (cols > 1)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 0,
                    mainAxisExtent: 150,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final hike = filteredHikes[index];
                      return HikeCard(
                        hike: hike,
                        onTap: () => _openHikeDetails(hike),
                      );
                    },
                    childCount: filteredHikes.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final hike = filteredHikes[index];
                      return HikeCard(
                        hike: hike,
                        onTap: () => _openHikeDetails(hike),
                      );
                    },
                    childCount: filteredHikes.length,
                  ),
                ),
              ),

            // Bottom space for navigation bar padding
            const SliverToBoxAdapter(
              child: SizedBox(height: 24),
            ),
          ],
        );
            },
          ),
        ),
      ),
    );
  }
}
