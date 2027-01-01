import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/community.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/hike_image.dart';
import '../widgets/responsive_layout.dart';
import 'community_detail_screen.dart';
import 'friends_screen.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCommunity(HikingCommunity community) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CommunityDetailScreen(communityId: community.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final communities = state.filteredCommunities;
    final joinedCount = state.joinedCommunities.length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Communities'),
        actions: [
          IconButton(
            tooltip: 'Friends & Connections',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsScreen()),
              );
            },
            icon: Badge(
              isLabelVisible: state.connectedFriends.isNotEmpty,
              label: Text('${state.connectedFriends.length}'),
              backgroundColor: AppTheme.forestGreen,
              child: const Icon(Icons.person_add_alt_1_outlined,
                  color: AppTheme.forestGreen),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.sageGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$joinedCount Joined',
                  style: const TextStyle(
                    color: AppTheme.forestGreenDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_community_fab',
        backgroundColor: AppTheme.forestGreen,
        foregroundColor: Colors.white,
        onPressed: () => _showCreateCommunitySheet(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Create Group',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 1180,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 680 ? 2 : 1;
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => state.setCommunitySearchQuery(val),
                decoration: InputDecoration(
                  hintText: 'Search hiking groups, camping, photography...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppTheme.forestGreen),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            state.setCommunitySearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          // Category Filter Chips
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Row(
                children: [
                  _categoryChip(
                    label: 'All Groups',
                    icon: Icons.grid_view_rounded,
                    selected: state.selectedCommunityCategory == null,
                    onTap: () => state.setSelectedCommunityCategory(null),
                  ),
                  const SizedBox(width: 8),
                  ...CommunityCategory.values.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _categoryChip(
                        label: cat.shortLabel,
                        icon: cat.icon,
                        selected: state.selectedCommunityCategory == cat,
                        onTap: () => state.setSelectedCommunityCategory(cat),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (communities.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.groups_outlined,
                title: 'No Communities Found',
                description:
                    'Try another category or start your own hiking group for fellow adventurers.',
                buttonText: 'Reset Filter',
                onButtonPressed: () {
                  _searchController.clear();
                  state.setCommunitySearchQuery('');
                  state.setSelectedCommunityCategory(null);
                },
              ),
            )
          else if (cols > 1)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 0,
                  mainAxisExtent: 332,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final community = communities[index];
                    return _buildCommunityCard(state, community);
                  },
                  childCount: communities.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final community = communities[index];
                    return _buildCommunityCard(state, community);
                  },
                  childCount: communities.length,
                ),
              ),
            ),
        ],
      );
          },
        ),
      ),
    );
  }

  Widget _categoryChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.forestGreen : AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppTheme.forestGreen : AppTheme.borderSubtle,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : AppTheme.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.textPrimary,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityCard(HikeState state, HikingCommunity community) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openCommunity(community),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover photo with category pill & joined status
            Stack(
              children: [
                HikeImage(
                  imageUrl: community.coverImageUrl,
                  title: community.name,
                  height: 145,
                  width: double.infinity,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.forestGreenDark.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(community.category.icon,
                            size: 13, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          community.category.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 14,
                  right: 14,
                  child: Text(
                    community.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    community.tagline,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppTheme.forestGreen),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          community.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      _statPill(Icons.people_outline, '${community.memberCount}'),
                      const SizedBox(width: 8),
                      _statPill(Icons.article_outlined, '${community.posts.length}'),
                      const SizedBox(width: 8),
                      _statPill(
                          Icons.event_outlined, '${community.upcomingTrips.length}'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _openCommunity(community),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('View Group'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: community.isJoined
                            ? OutlinedButton.icon(
                                onPressed: () =>
                                    state.toggleJoinCommunity(community.id),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.forestGreen,
                                  backgroundColor: AppTheme.sageGreen,
                                  side: const BorderSide(
                                      color: AppTheme.forestGreen),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 17),
                                label: const Text('Joined'),
                              )
                            : ElevatedButton.icon(
                                onPressed: () {
                                  state.toggleJoinCommunity(community.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Welcome to ${community.name}!'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                ),
                                icon: const Icon(Icons.group_add_outlined,
                                    size: 17),
                                label: const Text('Join Group'),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statPill(IconData icon, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.textSecondary),
          const SizedBox(width: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateCommunitySheet(BuildContext context, HikeState state) {
    final nameCtrl = TextEditingController();
    final taglineCtrl = TextEditingController();
    final locationCtrl = TextEditingController(text: 'Islamabad');
    final descCtrl = TextEditingController();
    CommunityCategory category = CommunityCategory.beginnerHikers;
    String coverUrl = SeedData.curatedStockPhotos.first.url;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Create Hiking Community',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Community Name',
                      hintText: 'e.g. Margalla Dawn Walkers',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: taglineCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Short Tagline',
                      hintText: 'e.g. Early weekend climbs & summit chai',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CommunityCategory>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: CommunityCategory.values
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.label),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(labelText: 'Region / City'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'About This Group',
                      hintText: 'Describe pace, values, and typical outings...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Choose Cover Photo',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 8,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final photo = SeedData.curatedStockPhotos[idx];
                        final selected = coverUrl == photo.url;
                        return GestureDetector(
                          onTap: () =>
                              setSheetState(() => coverUrl = photo.url),
                          child: Container(
                            width: 92,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.forestGreen
                                    : AppTheme.borderSubtle,
                                width: selected ? 2.5 : 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: HikeImage(
                                imageUrl: photo.url,
                                title: photo.caption,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter a community name.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                        state.createCommunity(
                          name: name,
                          tagline: taglineCtrl.text.trim().isEmpty
                              ? 'Connecting local hikers on every trail'
                              : taglineCtrl.text.trim(),
                          description: descCtrl.text.trim().isEmpty
                              ? 'A new HikeMate community built for safe, welcoming outdoor trips.'
                              : descCtrl.text.trim(),
                          category: category,
                          location: locationCtrl.text.trim().isEmpty
                              ? 'Islamabad'
                              : locationCtrl.text.trim(),
                          coverImageUrl: coverUrl,
                        );
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Community "$name" created!'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text('Create Community'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
