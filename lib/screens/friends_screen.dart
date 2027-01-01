import 'package:flutter/material.dart';
import '../models/social.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/responsive_layout.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final matches = state.peerMatches;
    final friends =
        matches.where((m) => m.peer.friendStatus == FriendStatus.connected).toList();
    final discover =
        matches.where((m) => m.peer.friendStatus != FriendStatus.connected).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Friends & Connections'),
      ),
      body: ResponsiveContainer(
        maxWidth: 880,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Summary Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.sageGreen,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.forestGreen.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people_alt_rounded,
                      color: AppTheme.forestGreen, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${friends.length} connected ${friends.length == 1 ? 'friend' : 'friends'} • ${discover.length} compatible hikers nearby',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.forestGreenDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (friends.isNotEmpty) ...[
              const Text(
                'Connected Friends',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...friends.map((m) => _peerCard(context, state, m, isFriend: true)),
              const SizedBox(height: 18),
            ],

            const Text(
              'Discover Hiking Buddies',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ranked by AI compatibility using your experience, fitness & interests.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 10),
            ...discover.map((m) => _peerCard(context, state, m, isFriend: false)),
          ],
        ),
      ),
    );
  }

  Widget _peerCard(
    BuildContext context,
    HikeState state,
    AiPeerMatch match, {
    required bool isFriend,
  }) {
    final p = match.peer;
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
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.forestGreen,
                child: Text(
                  p.avatarInitials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.sageGreen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${match.scorePercent}% match',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.forestGreenDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${p.city} • ${p.experience.label} • ${p.hikesCompleted} hikes',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isFriend)
                OutlinedButton(
                  onPressed: () => state.removeFriend(p.id),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.crimsonAlert,
                    side: const BorderSide(color: AppTheme.crimsonAlert),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                  ),
                  child: const Text('Remove', style: TextStyle(fontSize: 12)),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    state.sendFriendRequest(p.id);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Connected with ${p.name}!'),
                          duration: const Duration(seconds: 3),
                          persist: false,
                        ),
                      );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                  ),
                  child: const Text('Connect', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.bio,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DifficultyBadge(difficulty: p.preferredDifficulty, compact: true),
              ...p.interests.take(3).map(
                    (cat) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        cat.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
