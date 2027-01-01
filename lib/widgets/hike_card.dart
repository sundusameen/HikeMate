import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import 'difficulty_badge.dart';
import 'hike_image.dart';

class HikeCard extends StatelessWidget {
  final Hike hike;
  final VoidCallback onTap;
  final Widget? customTrailing;
  final bool showJoinBadge;

  const HikeCard({
    super.key,
    required this.hike,
    required this.onTap,
    this.customTrailing,
    this.showJoinBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final isSaved = state.isSaved(hike.id);
    final isJoined = state.isJoined(hike.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail image with badges
                Stack(
                  children: [
                    HikeImage(
                      imageUrl: hike.imageUrl,
                      title: hike.title,
                      width: 104,
                      height: 108,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    if (showJoinBadge && isJoined)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check, size: 10, color: Colors.white),
                              SizedBox(width: 2),
                              Text(
                                'Joined',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),

                // Details column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Difficulty badge + Bookmark / custom trailing
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          DifficultyBadge(
                            difficulty: hike.difficulty,
                            compact: true,
                          ),
                          const Spacer(),
                          if (customTrailing != null)
                            customTrailing!
                          else
                            InkWell(
                              onTap: () => state.toggleSaveHike(hike.id),
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                                  size: 20,
                                  color: isSaved ? AppTheme.forestGreen : AppTheme.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Title
                      Text(
                        hike.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Location
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppTheme.forestGreen,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              hike.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Duration, Trail vs Road Distance & Dynamic Price
                      Row(
                        children: [
                          Icon(Icons.hiking_rounded, size: 12, color: AppTheme.forestGreen),
                          const SizedBox(width: 2),
                          Text(
                            state.formatDistance(hike.distanceKm),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.directions_car_outlined, size: 12, color: AppTheme.textMuted),
                          const SizedBox(width: 2),
                          Text(
                            state.formatDistance(hike.roadDistanceKm),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              state.formattedDynamicPrice(hike),
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.forestGreen,
                              ),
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
      ),
    );
  }
}
