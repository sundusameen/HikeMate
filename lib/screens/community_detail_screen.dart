import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/community.dart';
import '../models/hike.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/hike_image.dart';
import '../widgets/responsive_layout.dart';
import 'group_chat_screen.dart';
import 'hike_details_screen.dart';

class CommunityDetailScreen extends StatefulWidget {
  final String communityId;

  const CommunityDetailScreen({
    super.key,
    required this.communityId,
  });

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final idx = state.communities.indexWhere((c) => c.id == widget.communityId);
    if (idx == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Community')),
        body: const Center(child: Text('This community is no longer available.')),
      );
    }
    final community = state.communities[idx];

    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: _tabController.index >= 2
          ? null
          : FloatingActionButton.extended(
              heroTag: 'comm_detail_fab',
              backgroundColor: AppTheme.forestGreen,
              foregroundColor: Colors.white,
              onPressed: () {
                if (_tabController.index == 0) {
                  _showNewPostSheet(context, state, community);
                } else {
                  _showNewTripSheet(context, state, community);
                }
              },
              icon: Icon(
                _tabController.index == 0
                    ? Icons.edit_outlined
                    : Icons.add_location_alt_outlined,
              ),
              label: Text(
                _tabController.index == 0 ? 'New Post' : 'Organize Trip',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: ResponsiveContainer(
        maxWidth: 960,
        child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 230,
            pinned: true,
            backgroundColor: AppTheme.forestGreen,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.45),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  HikeImage(
                    imageUrl: community.coverImageUrl,
                    title: community.name,
                    fit: BoxFit.cover,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            community.category.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          community.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.people_outline,
                                size: 14, color: Colors.white70),
                            const SizedBox(width: 4),
                            Text(
                              '${community.memberCount} members • ${community.location}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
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
          ),
          SliverToBoxAdapter(
            child: Container(
              color: AppTheme.surface,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      community.tagline,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  community.isJoined
                      ? OutlinedButton.icon(
                          onPressed: () =>
                              state.toggleJoinCommunity(community.id),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Joined'),
                        )
                      : ElevatedButton(
                          onPressed: () =>
                              state.toggleJoinCommunity(community.id),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                          ),
                          child: const Text('Join'),
                        ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabHeaderDelegate(
              TabBar(
                controller: _tabController,
                labelColor: AppTheme.forestGreen,
                unselectedLabelColor: AppTheme.textSecondary,
                indicatorColor: AppTheme.forestGreen,
                indicatorWeight: 2.5,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                tabs: [
                  Tab(text: 'Feed (${community.posts.length})'),
                  Tab(text: 'Trips (${community.upcomingTrips.length})'),
                  Tab(text: 'Chat (${state.getGroupMessages(community.id).length})'),
                  const Tab(text: 'About'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildFeedTab(context, state, community),
            _buildTripsTab(context, state, community),
            GroupChatPanel(
              groupId: community.id,
              groupName: community.name,
            ),
            _buildAboutTab(community),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildFeedTab(
      BuildContext context, HikeState state, HikingCommunity community) {
    if (community.posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.forum_outlined,
                  size: 48, color: AppTheme.textMuted),
              const SizedBox(height: 12),
              const Text(
                'No posts yet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Share a trail report, photo, or tip with group members.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      itemCount: community.posts.length,
      itemBuilder: (context, index) {
        final post = community.posts[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.forestGreen,
                      child: Text(
                        post.authorInitials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.authorName,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${post.authorRole} • ${post.timeAgo}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  post.content,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (post.photoUrl != null) ...[
                const SizedBox(height: 12),
                HikeImage(
                  imageUrl: post.photoUrl!,
                  title: post.authorName,
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          state.toggleLikePost(community.id, post.id),
                      icon: Icon(
                        post.isLikedByUser
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: post.isLikedByUser
                            ? AppTheme.crimsonAlert
                            : AppTheme.textSecondary,
                      ),
                      label: Text(
                        '${post.likesCount} Likes',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: post.isLikedByUser
                              ? AppTheme.crimsonAlert
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _showCommentsSheet(
                          context, state, community, post),
                      icon: const Icon(
                        Icons.mode_comment_outlined,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      label: Text(
                        '${post.comments.length} Comments',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTripsTab(
      BuildContext context, HikeState state, HikingCommunity community) {
    if (community.upcomingTrips.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No upcoming group trips yet. Tap "Organize Trip" to schedule one!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      itemCount: community.upcomingTrips.length,
      itemBuilder: (context, index) {
        final trip = community.upcomingTrips[index];
        final linkedHike = trip.linkedHikeId != null
            ? state.findHikeById(trip.linkedHikeId!)
            : null;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DifficultyBadge(difficulty: trip.difficulty, compact: true),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.sageGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${trip.spotsRemaining} spots left',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.forestGreenDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                trip.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 13, color: AppTheme.forestGreen),
                  const SizedBox(width: 6),
                  Text(
                    trip.dateLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 13, color: AppTheme.forestGreen),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${trip.meetupPoint} • Host: ${trip.hostName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  trip.isUserJoined
                      ? OutlinedButton.icon(
                          onPressed: () => state.toggleJoinCommunityTrip(
                            community.id,
                            trip.id,
                          ),
                          icon: const Icon(Icons.check_circle_rounded, size: 16),
                          label: Text('Going (${trip.attendeeNames.length})'),
                        )
                      : ElevatedButton.icon(
                          onPressed: trip.spotsRemaining <= 0
                              ? null
                              : () {
                                  state.toggleJoinCommunityTrip(
                                    community.id,
                                    trip.id,
                                  );
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text('RSVP confirmed for "${trip.title}"!'),
                                        duration: const Duration(seconds: 3),
                                        persist: false,
                                      ),
                                    );
                                },
                          icon: const Icon(Icons.event_available_rounded, size: 16),
                          label: Text(
                            trip.spotsRemaining <= 0 ? 'Event Full' : 'Join Event',
                          ),
                        ),
                  if (linkedHike != null)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => HikeDetailsScreen(hike: linkedHike),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(
                        'Trip & Price (${state.formattedDynamicPrice(linkedHike)}/pax)',
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAboutTab(HikingCommunity community) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'About This Community',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                community.description,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Divider(height: 24, color: AppTheme.borderSubtle),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.forestGreen,
                    child: Text(
                      community.leadInitials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community.leadName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Text(
                        'Community Lead & Organizer',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Trail Etiquette & Guidelines',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '• Leave No Trace: pack out every wrapper and bottle.\n'
                '• Respect pace groups and stay within visual range of the sweep guide.\n'
                '• Carry adequate hydration and weather layers.\n'
                '• Keep shared photos respectful and get consent for close-ups.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.55,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCommentsSheet(
    BuildContext context,
    HikeState state,
    HikingCommunity community,
    CommunityPost post,
  ) {
    final commentCtrl = TextEditingController();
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
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comments (${post.comments.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: post.comments.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'No comments yet. Start the conversation!',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: post.comments.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final c = post.comments[idx];
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: AppTheme.sageGreen,
                                  child: Text(
                                    c.authorInitials,
                                    style: const TextStyle(
                                      color: AppTheme.forestGreenDark,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceMuted,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              c.authorName,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              c.timeAgo,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          c.content,
                                          style: const TextStyle(fontSize: 12.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Write a comment...',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.forestGreen,
                      ),
                      onPressed: () {
                        final text = commentCtrl.text.trim();
                        if (text.isEmpty) return;
                        state.addCommentToPost(community.id, post.id, text);
                        commentCtrl.clear();
                        setSheetState(() {});
                      },
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 19),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showNewPostSheet(
      BuildContext context, HikeState state, HikingCommunity community) {
    final contentCtrl = TextEditingController();
    String? selectedPhotoUrl;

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Post to ${community.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Share trail conditions, photos, or questions with the group...',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Attach a Photo (Optional)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 60,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 7,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      if (idx == 0) {
                        final none = selectedPhotoUrl == null;
                        return GestureDetector(
                          onTap: () =>
                              setSheetState(() => selectedPhotoUrl = null),
                          child: Container(
                            width: 68,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: none
                                    ? AppTheme.forestGreen
                                    : AppTheme.borderSubtle,
                                width: none ? 2 : 1,
                              ),
                            ),
                            child: const Center(
                              child: Text('None',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        );
                      }
                      final photo = SeedData.curatedStockPhotos[idx - 1];
                      final selected = selectedPhotoUrl == photo.url;
                      return GestureDetector(
                        onTap: () =>
                            setSheetState(() => selectedPhotoUrl = photo.url),
                        child: Container(
                          width: 84,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.forestGreen
                                  : AppTheme.borderSubtle,
                              width: selected ? 2.4 : 1,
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final text = contentCtrl.text.trim();
                      if (text.isEmpty) return;
                      state.addPostToCommunity(
                        community.id,
                        content: text,
                        photoUrl: selectedPhotoUrl,
                      );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Publish Post'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showNewTripSheet(
      BuildContext context, HikeState state, HikingCommunity community) {
    final titleCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: 'Sat, 28 Nov • 06:30 AM');
    final meetupCtrl = TextEditingController(text: 'F-9 Park Gate 2');
    final spotsCtrl = TextEditingController(text: '12');
    HikeDifficulty difficulty = HikeDifficulty.moderate;
    String? linkedHikeId =
        state.allHikes.isNotEmpty ? state.allHikes.first.id : null;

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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Organize Community Trip',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Event Title',
                      hintText: 'e.g. Saturday Sunrise Ridge Walk',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dateCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Date & Time'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: meetupCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Meetup Location'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<HikeDifficulty>(
                          initialValue: difficulty,
                          decoration:
                              const InputDecoration(labelText: 'Difficulty'),
                          items: HikeDifficulty.values
                              .map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(d.label),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setSheetState(() => difficulty = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: spotsCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Spots'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: linkedHikeId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Link Destination (Optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('No linked destination'),
                      ),
                      ...state.allHikes.map((h) => DropdownMenuItem<String?>(
                            value: h.id,
                            child: Text(
                              h.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )),
                    ],
                    onChanged: (val) =>
                        setSheetState(() => linkedHikeId = val),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        state.addTripToCommunity(
                          community.id,
                          CommunityTrip(
                            id: 'ct-${DateTime.now().millisecondsSinceEpoch}',
                            title: title,
                            dateLabel: dateCtrl.text.trim(),
                            meetupPoint: meetupCtrl.text.trim(),
                            difficulty: difficulty,
                            spotsRemaining:
                                int.tryParse(spotsCtrl.text.trim()) ?? 10,
                            hostName: state.displayUserName,
                            linkedHikeId: linkedHikeId,
                          ),
                        );
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Publish Trip'),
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

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabHeaderDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar;
}
