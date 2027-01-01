import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/empty_state.dart';
import '../widgets/hike_image.dart';
import '../widgets/responsive_layout.dart';
import 'hike_details_screen.dart';

class MyHikesScreen extends StatelessWidget {
  final VoidCallback onExploreTapped;

  const MyHikesScreen({
    super.key,
    required this.onExploreTapped,
  });

  void _openHikeDetails(BuildContext context, Hike hike) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HikeDetailsScreen(hike: hike),
      ),
    );
  }

  void _confirmLeaveHike(BuildContext context, HikeState state, Hike hike) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Leave Hike?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to cancel your slot for "${hike.title}"? Your spot will be made available for others.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep My Slot'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonAlert,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              state.leaveHike(hike.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('You have left "${hike.title}".'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Leave Hike'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final joinedHikes = state.joinedHikes;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Hikes'),
        actions: [
          if (joinedHikes.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.sageGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${joinedHikes.length} Registered',
                    style: const TextStyle(
                      color: AppTheme.forestGreenDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: joinedHikes.isEmpty
          ? EmptyState(
              icon: Icons.hiking_rounded,
              title: 'No Hikes Joined Yet',
              description:
                  'You haven\'t joined any upcoming trail groups. Browse trails around Islamabad and reserve your slot!',
              buttonText: 'Explore Hiking Trails',
              onButtonPressed: onExploreTapped,
            )
          : ResponsiveContainer(
              maxWidth: 920,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                physics: const BouncingScrollPhysics(),
                itemCount: joinedHikes.length,
                itemBuilder: (context, index) {
                  final hike = joinedHikes[index];
                  return _buildJoinedHikeCard(context, state, hike);
                },
              ),
            ),
    );
  }

  Widget _buildJoinedHikeCard(BuildContext context, HikeState state, Hike hike) {
    final booking = state.getBooking(hike.id);
    final totalPriceText = booking != null
        ? booking.breakdown.formattedTotal
        : state.formattedDynamicPrice(hike);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with image and joined tag
          InkWell(
            onTap: () => _openHikeDetails(context, hike),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: Stack(
              children: [
                HikeImage(
                  imageUrl: hike.imageUrl,
                  title: hike.title,
                  height: 130,
                  width: double.infinity,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Confirmed Participant',
                          style: TextStyle(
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
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      totalPriceText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DifficultyBadge(difficulty: hike.difficulty, compact: true),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, size: 13, color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          hike.durationText,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Trail ${state.formatDistance(hike.distanceKm)} • Road ${state.formatDistance(hike.roadDistanceKm)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hike.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: AppTheme.forestGreen),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        hike.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined, size: 16, color: AppTheme.forestGreen),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${hike.formattedDate} • ${hike.meetupTime}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        booking != null
                            ? '${booking.configuration.participants} pax • ${booking.configuration.vehicleType.shortLabel}'
                            : 'Guide: ${hike.organizer.name}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Action buttons: Details & Leave Hike
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _openHikeDetails(context, hike),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmLeaveHike(context, state, hike),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.crimsonLight,
                          foregroundColor: AppTheme.crimsonAlert,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Leave Hike'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
