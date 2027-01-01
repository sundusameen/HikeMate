import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../models/social.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/gallery_viewer.dart';
import '../widgets/hike_image.dart';
import '../widgets/price_breakdown_card.dart';
import '../widgets/responsive_layout.dart';
import 'ai_hub_screen.dart';

class HikeDetailsScreen extends StatefulWidget {
  final Hike hike;
  final BookingConfiguration? initialConfig;

  const HikeDetailsScreen({
    super.key,
    required this.hike,
    this.initialConfig,
  });

  @override
  State<HikeDetailsScreen> createState() => _HikeDetailsScreenState();
}

class _HikeDetailsScreenState extends State<HikeDetailsScreen> {
  final PageController _galleryController = PageController();
  int _currentPhotoIndex = 0;
  BookingConfiguration? _config;

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  void _ensureConfig(HikeState state, Hike currentHike) {
    final existingBooking = state.getBooking(currentHike.id);
    if (existingBooking != null) {
      _config = existingBooking.configuration;
      return;
    }
    _config ??= widget.initialConfig ?? state.defaultBookingConfig(currentHike);
    // Keep selected activity IDs valid if admin removed an activity
    final validIds = currentHike.activities.map((a) => a.id).toSet();
    final filtered = _config!.selectedActivityIds.intersection(validIds);
    if (filtered.length != _config!.selectedActivityIds.length) {
      _config = _config!.copyWith(selectedActivityIds: filtered);
    }
  }

  void _openGallery(Hike hike, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GalleryViewerScreen(
          title: hike.title,
          photos: hike.gallery,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final currentHike = state.findHikeById(widget.hike.id) ?? widget.hike;
    final isJoined = state.isJoined(currentHike.id);
    final isSaved = state.isSaved(currentHike.id);
    final booking = state.getBooking(currentHike.id);

    _ensureConfig(state, currentHike);
    final activeConfig = _config!;
    final breakdown = state.calculateBreakdown(currentHike, activeConfig);
    final maxAllowedPax = isJoined
        ? activeConfig.participants
        : (currentHike.availableSlots > 0 ? currentHike.availableSlots : 1);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // Swipeable Destination Photo Gallery Hero
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            stretch: true,
            backgroundColor: AppTheme.forestGreen,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.48),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withValues(alpha: 0.48),
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 20),
                    tooltip: 'Open Gallery',
                    onPressed: () => _openGallery(currentHike, _currentPhotoIndex),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withValues(alpha: 0.48),
                  child: IconButton(
                    icon: Icon(
                      isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                      color: isSaved ? const Color(0xFFFFD166) : Colors.white,
                      size: 20,
                    ),
                    onPressed: () {
                      state.toggleSaveHike(currentHike.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            state.isSaved(currentHike.id)
                                ? 'Saved "${currentHike.title}" to your saved list.'
                                : 'Removed from saved list.',
                          ),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _galleryController,
                    itemCount: currentHike.gallery.length,
                    onPageChanged: (idx) => setState(() => _currentPhotoIndex = idx),
                    itemBuilder: (context, index) {
                      final photo = currentHike.gallery[index];
                      return GestureDetector(
                        onTap: () => _openGallery(currentHike, index),
                        child: HikeImage(
                          imageUrl: photo.url,
                          title: currentHike.title,
                          fit: BoxFit.cover,
                        ),
                      );
                    },
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.8),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DifficultyBadge(difficulty: currentHike.difficulty),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                currentHike.region,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.photo_library_outlined,
                                      size: 13, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_currentPhotoIndex + 1}/${currentHike.gallery.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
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
                        Text(
                          currentHike.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Details Body
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 960,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail Gallery Strip
                  if (currentHike.gallery.length > 1) ...[
                    _buildGalleryStrip(currentHike),
                    const SizedBox(height: 16),
                  ],

                  // Confirmed Booking Banner (if user already booked)
                  if (isJoined && booking != null) ...[
                    _buildConfirmedBanner(booking, currentHike),
                    const SizedBox(height: 16),
                  ],

                  // Location & Date Card
                  _buildLocationDateCard(currentHike),
                  const SizedBox(height: 14),

                  // Separate Trail vs Road Distance + Duration + Elevation
                  _buildMetricsGrid(state, currentHike),
                  const SizedBox(height: 18),

                  // Travel Information
                  _buildTravelInfoCard(state, currentHike),
                  const SizedBox(height: 18),

                  // Participant Slots Tracker
                  _buildSlotsCard(currentHike),
                  const SizedBox(height: 20),

                  // Description
                  const Text(
                    'Trail Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currentHike.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Trail Highlights
                  const Text(
                    'Trail Highlights',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...currentHike.highlights.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Interactive Destination Activities with Dynamic Pricing
                  if (currentHike.activities.isNotEmpty) ...[
                    _buildActivitiesSection(
                      state: state,
                      hike: currentHike,
                      config: activeConfig,
                      readOnly: isJoined,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Trip Pricing Configurator
                  _buildTripConfigurator(
                    hike: currentHike,
                    config: activeConfig,
                    maxPax: maxAllowedPax,
                    readOnly: isJoined,
                    rates: state.pricingRates,
                  ),
                  const SizedBox(height: 16),

                  // Transparent Itemized Price Breakdown
                  PriceBreakdownCard(
                    breakdown: breakdown,
                    trailDistanceKm: currentHike.distanceKm,
                    roadDistanceKm: currentHike.roadDistanceKm,
                    vehicleType: activeConfig.vehicleType,
                    includeTransport: activeConfig.includeRoundTripTransport,
                    includeEquipment: activeConfig.includeEquipment,
                    guidesCount: activeConfig.guidesCount,
                    durationDays: currentHike.durationDays,
                    nights: currentHike.nights,
                    mealsCount: currentHike.mealsCount,
                    formatDistance: state.formatDistance,
                  ),
                  const SizedBox(height: 20),

                  // Organizer Card
                  _buildOrganizerCard(context, currentHike),
                  const SizedBox(height: 16),

                  // What's included & Equipment
                  _buildWhatsIncludedCard(currentHike),
                  if (currentHike.equipmentList.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildEquipmentListCard(currentHike),
                  ],
                  const SizedBox(height: 18),
                  _buildReviewsSection(context, state, currentHike),
                  const SizedBox(height: 112), // padding for sticky bottom bar
                ],
              ),
            ),
            ),
          ),
        ],
      ),

      // Bottom Sticky Booking Bar
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
          border: const Border(top: BorderSide(color: AppTheme.borderSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isJoined
                        ? 'Booked Total (${activeConfig.participants} pax)'
                        : 'Total (${activeConfig.participants} pax)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    breakdown.formattedTotal,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.forestGreen,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    '${breakdown.formattedPerPerson} / person',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: isJoined
                    ? OutlinedButton.icon(
                        onPressed: () =>
                            _showLeaveConfirmation(context, state, currentHike),
                        icon: const Icon(Icons.check_circle,
                            size: 18, color: AppTheme.forestGreen),
                        label: const Text('Joined • Leave'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.forestGreen,
                          side: const BorderSide(
                              color: AppTheme.forestGreen, width: 1.6),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      )
                    : ElevatedButton(
                        onPressed: currentHike.isSoldOut
                            ? null
                            : () => _handleJoin(
                                context, state, currentHike, activeConfig),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.forestGreen,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          currentHike.isSoldOut
                              ? 'Sold Out'
                              : 'Book Adventure',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
              ),
            ],
          ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryStrip(Hike hike) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Destination Gallery',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: () => _openGallery(hike, _currentPhotoIndex),
              icon: const Icon(Icons.photo_library_outlined, size: 15),
              label: Text('View all (${hike.gallery.length})'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: hike.gallery.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = index == _currentPhotoIndex;
              return GestureDetector(
                onTap: () {
                  _galleryController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppTheme.forestGreen
                          : AppTheme.borderSubtle,
                      width: selected ? 2.4 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: HikeImage(
                      imageUrl: hike.gallery[index].url,
                      title: hike.gallery[index].caption,
                      width: 96,
                      height: 68,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmedBanner(TripBooking booking, Hike hike) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.sageGreen,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.forestGreen.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_rounded, color: AppTheme.forestGreen, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Booking Confirmed',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.forestGreenDark,
                  ),
                ),
                Text(
                  '${booking.configuration.participants} ${booking.configuration.participants == 1 ? 'hiker' : 'hikers'} • ${booking.configuration.vehicleType.shortLabel} • ${booking.breakdown.formattedTotal}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDateCard(Hike hike) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.sageGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.location_on, size: 20, color: AppTheme.forestGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Destination Location',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      hike.location,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppTheme.borderSubtle),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.sageGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.calendar_today_rounded,
                    size: 20, color: AppTheme.forestGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Date & Meetup Time',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${hike.formattedDate} • ${hike.meetupTime}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'Meet: ${hike.meetupPoint}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(HikeState state, Hike hike) {
    return Column(
      children: [
        Row(
          children: [
            _buildMetricItem(
              icon: Icons.hiking_rounded,
              label: 'Trail Distance',
              value: state.formatDistance(hike.distanceKm),
            ),
            const SizedBox(width: 8),
            _buildMetricItem(
              icon: Icons.directions_car_outlined,
              label: 'Road Distance',
              value: '${state.formatDistance(hike.roadDistanceKm)} (1-way)',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildMetricItem(
              icon: Icons.timer_outlined,
              label: 'Duration',
              value: hike.durationText,
            ),
            const SizedBox(width: 8),
            _buildMetricItem(
              icon: Icons.terrain_rounded,
              label: 'Elevation Gain',
              value: '+${hike.elevationGainMeters} m',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppTheme.sageGreen,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 17, color: AppTheme.forestGreen),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTravelInfoCard(HikeState state, Hike hike) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.route_rounded, size: 18, color: AppTheme.forestGreen),
              SizedBox(width: 8),
              Text(
                'Travel Information',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hike.travelInfo,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _infoTag(Icons.wb_sunny_outlined, 'Best: ${hike.bestSeason}'),
              _infoTag(hike.recommendedVehicle.icon,
                  'Best Vehicle: ${hike.recommendedVehicle.shortLabel}'),
              _infoTag(Icons.landscape_outlined, 'Max Alt: ${hike.altitudeMeters}m'),
              _infoTag(Icons.directions_car_outlined,
                  'Road: ${state.formatDistance(hike.roadDistanceKm * 2)} return'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.forestGreen),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesSection({
    required HikeState state,
    required Hike hike,
    required BookingConfiguration config,
    required bool readOnly,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Destination Activities',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${config.selectedActivityIds.length}/${hike.activities.length} selected',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          readOnly
              ? 'Activities included in your confirmed reservation.'
              : 'Tap to add or remove experiences. Prices update automatically by duration, gear, guides & participants.',
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ...hike.activities.map((activity) {
          final isSelected = config.selectedActivityIds.contains(activity.id);
          final price = activity.calculateTotalPkr(
            participants: config.participants,
            rates: state.pricingRates,
            includeEquipment: config.includeEquipment,
            guidesCount: config.guidesCount,
          );
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.sageGreen.withValues(alpha: 0.65)
                  : AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppTheme.forestGreen : AppTheme.borderSubtle,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: readOnly
                  ? null
                  : () {
                      setState(() {
                        final next = Set<String>.from(config.selectedActivityIds);
                        if (isSelected) {
                          next.remove(activity.id);
                        } else {
                          next.add(activity.id);
                        }
                        _config = config.copyWith(selectedActivityIds: next);
                      });
                    },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.forestGreen
                            : AppTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        activity.category.icon,
                        size: 18,
                        color: isSelected ? Colors.white : AppTheme.forestGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  activity.name,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                PriceBreakdown.formatPkr(price),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.forestGreenDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            activity.description,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _miniChip(activity.category.label),
                              _miniChip('${activity.durationHours.toStringAsFixed(activity.durationHours % 1 == 0 ? 0 : 1)} hrs'),
                              if (activity.equipmentCostPerPersonPkr > 0)
                                _miniChip(config.includeEquipment
                                    ? 'Gear incl.'
                                    : '+Gear opt.'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!readOnly) ...[
                      const SizedBox(width: 6),
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        color: isSelected
                            ? AppTheme.forestGreen
                            : AppTheme.textMuted,
                        size: 22,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _miniChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildTripConfigurator({
    required Hike hike,
    required BookingConfiguration config,
    required int maxPax,
    required bool readOnly,
    required PricingRates rates,
  }) {
    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, size: 18, color: AppTheme.forestGreen),
              const SizedBox(width: 8),
              Text(
                readOnly ? 'Booking Configuration' : 'Customize Your Trip',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Participants Stepper
          _stepperRow(
            label: 'Participants',
            subtitle: readOnly
                ? 'Reserved hiker slots'
                : 'Max available: $maxPax slots',
            value: config.participants,
            min: 1,
            max: maxPax,
            enabled: !readOnly,
            onChanged: (val) => setState(() {
              _config = config.copyWith(participants: val);
            }),
          ),
          const Divider(height: 20, color: AppTheme.borderSubtle),

          // Optional Mountain Guide Toggle + Stepper
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: config.guidesCount > 0,
            activeThumbColor: AppTheme.forestGreen,
            onChanged: readOnly
                ? null
                : (val) => setState(() {
                      _config = config.copyWith(guidesCount: val ? 1 : 0);
                    }),
            title: const Text(
              'Add Mountain Guide (Optional)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              config.guidesCount > 0
                  ? 'PKR ${rates.guideDayRatePkr} / guide / day'
                  : 'Self-guided • Toggle on to add a certified guide',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ),
          if (config.guidesCount > 0) ...[
            const SizedBox(height: 6),
            _stepperRow(
              label: 'Number of Guides',
              subtitle: 'Recommended 1 guide per 10–12 hikers',
              value: config.guidesCount,
              min: 1,
              max: 4,
              enabled: !readOnly,
              onChanged: (val) => setState(() {
                _config = config.copyWith(guidesCount: val);
              }),
            ),
          ],
          const Divider(height: 20, color: AppTheme.borderSubtle),

          // Round-trip Transport Switch
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: config.includeRoundTripTransport,
            activeThumbColor: AppTheme.forestGreen,
            onChanged: readOnly
                ? null
                : (val) => setState(() {
                      _config = config.copyWith(includeRoundTripTransport: val);
                    }),
            title: const Text(
              'Include Round-Trip Transport',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Calculated using road distance & vehicle rate/km',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ),

          if (config.includeRoundTripTransport) ...[
            const SizedBox(height: 6),
            const Text(
              'Vehicle Type',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: VehicleType.values.map((vt) {
                final selected = config.vehicleType == vt;
                final rate = rates.rateForVehicle(vt).round();
                return ChoiceChip(
                  selected: selected,
                  onSelected: readOnly
                      ? null
                      : (_) => setState(() {
                            _config = config.copyWith(vehicleType: vt);
                          }),
                  label: Text(
                    '${vt.shortLabel} (PKR $rate/km)',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected ? Colors.white : AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const Divider(height: 20, color: AppTheme.borderSubtle),

          // Equipment Switch
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: config.includeEquipment,
            activeThumbColor: AppTheme.forestGreen,
            onChanged: readOnly
                ? null
                : (val) => setState(() {
                      _config = config.copyWith(includeEquipment: val);
                    }),
            title: const Text(
              'Include Equipment Package',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'PKR ${rates.equipmentPackagePerPersonPkr}/hiker base gear + activity gear add-ons',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _stepperRow({
    required String label,
    required String subtitle,
    required int value,
    required int min,
    required int max,
    required bool enabled,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: enabled && value > min ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              ),
              SizedBox(
                width: 26,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: enabled && value < max ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlotsCard(Hike hike) {
    final progress = hike.maxSlots > 0 ? hike.bookedSlots / hike.maxSlots : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.group_outlined, size: 18, color: AppTheme.forestGreen),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Available Participant Slots',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hike.availableSlots > 3
                      ? AppTheme.sageGreen
                      : AppTheme.amberLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${hike.availableSlots} left',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: hike.availableSlots > 3
                        ? AppTheme.forestGreenDark
                        : AppTheme.earthAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppTheme.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                hike.availableSlots > 3
                    ? AppTheme.forestGreen
                    : AppTheme.earthAmber,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${hike.bookedSlots} hikers registered',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                'Max group: ${hike.maxSlots}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerCard(BuildContext context, Hike hike) {
    return Container(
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
            'Hike Organizer',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.forestGreen,
                child: Text(
                  hike.organizer.avatarInitials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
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
                            hike.organizer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 14, color: AppTheme.forestGreen),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hike.organizer.role,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 14, color: Color(0xFFFFB703)),
                        const SizedBox(width: 3),
                        Text(
                          '${hike.organizer.rating} (${hike.organizer.hikesLed} hikes led)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline_rounded,
                    color: AppTheme.forestGreen),
                tooltip: 'Contact Organizer',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Contact ${hike.organizer.name}: ${hike.organizer.contact}'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsIncludedCard(Hike hike) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.backpack_outlined, size: 18, color: AppTheme.forestGreen),
              SizedBox(width: 8),
              Text(
                "What's Included",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...hike.whatsIncluded.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.forestGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentListCard(Hike hike) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.checklist_rounded, size: 18, color: AppTheme.forestGreen),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recommended Gear Checklist',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AiHubScreen(
                        initialTab: 4,
                        initialGearHikeId: hike.id,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                label: const Text('AI Gear', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: hike.equipmentList
                .map(
                  (gear) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Text(
                      gear,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection(
      BuildContext context, HikeState state, Hike hike) {
    final reviews = state.getTrailReviews(hike.id);
    final avg = state.averageRatingForHike(hike.id);

    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.reviews_outlined,
                  size: 18, color: AppTheme.forestGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trail Reviews & Photos',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      avg != null
                          ? '${avg.toStringAsFixed(1)} ★ • ${reviews.length} ${reviews.length == 1 ? 'review' : 'reviews'}'
                          : 'Be the first to share a review & photo',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showWriteReviewSheet(context, state, hike),
                icon: const Icon(Icons.rate_review_outlined, size: 15),
                label: const Text('Review', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
            ],
          ),
          if (reviews.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...reviews.map((TrailReview r) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppTheme.forestGreen,
                            child: Text(
                              r.authorInitials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              r.authorName,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              5,
                              (i) => Icon(
                                i < r.rating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 14,
                                color: const Color(0xFFFFB703),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        r.comment,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (r.photoUrl != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: HikeImage(
                            imageUrl: r.photoUrl!,
                            title: r.authorName,
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  void _showWriteReviewSheet(
      BuildContext context, HikeState state, Hike hike) {
    final commentCtrl = TextEditingController();
    int rating = 5;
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review ${hike.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final star = i + 1;
                      return IconButton(
                        onPressed: () => setSheetState(() => rating = star),
                        icon: Icon(
                          star <= rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 32,
                          color: const Color(0xFFFFB703),
                        ),
                      );
                    }),
                  ),
                  TextField(
                    controller: commentCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Your Review',
                      hintText: 'Share trail conditions, views, and tips...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Share a Trail Photo (Optional)',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary),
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
                              width: 64,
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
                            width: 82,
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
                        final text = commentCtrl.text.trim();
                        if (text.isEmpty) return;
                        state.addTrailReview(
                          hikeId: hike.id,
                          rating: rating,
                          comment: text,
                          photoUrl: selectedPhotoUrl,
                        );
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Trail review published!'),
                              duration: Duration(seconds: 3),
                              persist: false,
                            ),
                          );
                      },
                      child: const Text('Submit Review'),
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

  void _handleJoin(
    BuildContext context,
    HikeState state,
    Hike hike,
    BookingConfiguration config,
  ) {
    final preview = state.calculateBreakdown(hike, config);
    final success = state.bookHikeWithConfig(hike.id, config);
    if (success) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(Icons.check_circle_rounded,
              color: AppTheme.forestGreen, size: 48),
          title: const Text(
            'Adventure Booked!',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'You reserved ${config.participants} ${config.participants == 1 ? 'spot' : 'spots'} for "${hike.title}" on ${hike.formattedDate}.\n\n'
            'Total: ${preview.formattedTotal} (${preview.formattedPerPerson}/person).\n'
            'View your full receipt inside the "My Hikes" tab.',
            style: const TextStyle(fontSize: 13.5, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Awesome!'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Could not book hike: either already booked or insufficient slots.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showLeaveConfirmation(
      BuildContext context, HikeState state, Hike hike) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Cancel Booking?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Are you sure you want to cancel your reservation for "${hike.title}"? Your spots will be released for other hikers.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonAlert,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              state.leaveHike(hike.id);
              setState(() {
                _config = state.defaultBookingConfig(hike);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Left "${hike.title}". Slots have been released.'),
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
}
