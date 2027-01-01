import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/community.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/hike_image.dart';
import '../widgets/responsive_layout.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Admin Dashboard'),
            Text(
              'Manage trips, galleries, activities, pricing & communities',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppTheme.forestGreen,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.forestGreen,
          labelStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(Icons.tune_rounded, size: 18), text: 'Pricing'),
            Tab(icon: Icon(Icons.terrain_rounded, size: 18), text: 'Trips & Media'),
            Tab(icon: Icon(Icons.groups_rounded, size: 18), text: 'Communities'),
            Tab(icon: Icon(Icons.analytics_outlined, size: 18), text: 'Overview'),
          ],
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 980,
        child: TabBarView(
          controller: _tabController,
          children: [
            _PricingTab(state: state),
            _TripsMediaTab(state: state),
            _CommunitiesAdminTab(state: state),
            _OverviewTab(state: state),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// TAB 1: CONFIGURABLE PRICING RATES
// ===========================================================================
class _PricingTab extends StatelessWidget {
  final HikeState state;
  const _PricingTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final rates = state.pricingRates;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        // Formula banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.sageGreen,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.forestGreen.withValues(alpha: 0.22),
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.functions_rounded,
                      size: 18, color: AppTheme.forestGreenDark),
                  SizedBox(width: 6),
                  Text(
                    'Active Pricing Formula',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.forestGreenDark,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                'Total = Transportation (road km × vehicle rate) + Accommodation + Meals + Guides + Equipment + Activities + Service Fee',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _sectionCard(
          title: 'Vehicle Transport Rates (PKR / road km)',
          subtitle: 'Applied strictly to round-trip road distance, never trail km.',
          children: VehicleType.values.map((vt) {
            final current = rates.rateForVehicle(vt);
            return _rateSlider(
              label: vt.label,
              valueLabel: 'PKR ${current.round()}/km',
              value: current,
              min: 10,
              max: 180,
              divisions: 34,
              onChanged: (val) {
                final nextMap = Map<VehicleType, double>.from(rates.vehicleRatePerKm);
                nextMap[vt] = val.roundToDouble();
                state.updatePricingRates(rates.copyWith(vehicleRatePerKm: nextMap));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        _sectionCard(
          title: 'Core Trip & Service Rates',
          subtitle: 'Updates reflect instantaneously on Home & Trip Details.',
          children: [
            _rateSlider(
              label: 'Accommodation (per night / hiker)',
              valueLabel: PriceBreakdown.formatPkr(rates.accommodationPerNightPkr),
              value: rates.accommodationPerNightPkr.toDouble(),
              min: 800,
              max: 8000,
              divisions: 36,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(accommodationPerNightPkr: val.round()),
              ),
            ),
            _rateSlider(
              label: 'Meals (per meal / hiker)',
              valueLabel: PriceBreakdown.formatPkr(rates.mealRatePerPersonPkr),
              value: rates.mealRatePerPersonPkr.toDouble(),
              min: 300,
              max: 2500,
              divisions: 22,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(mealRatePerPersonPkr: val.round()),
              ),
            ),
            _rateSlider(
              label: 'Mountain Guide (per guide / day)',
              valueLabel: PriceBreakdown.formatPkr(rates.guideDayRatePkr),
              value: rates.guideDayRatePkr.toDouble(),
              min: 1500,
              max: 12000,
              divisions: 21,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(guideDayRatePkr: val.round()),
              ),
            ),
            _rateSlider(
              label: 'Equipment Package (per hiker)',
              valueLabel: PriceBreakdown.formatPkr(rates.equipmentPackagePerPersonPkr),
              value: rates.equipmentPackagePerPersonPkr.toDouble(),
              min: 300,
              max: 4500,
              divisions: 21,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(equipmentPackagePerPersonPkr: val.round()),
              ),
            ),
            _rateSlider(
              label: 'Activity Duration Multiplier',
              valueLabel: '${rates.activityDurationMultiplier.toStringAsFixed(2)}×',
              value: rates.activityDurationMultiplier,
              min: 0.6,
              max: 2.0,
              divisions: 28,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(activityDurationMultiplier: val),
              ),
            ),
            _rateSlider(
              label: 'Platform Service Fee',
              valueLabel: '${rates.serviceFeePercent.toStringAsFixed(1)}%',
              value: rates.serviceFeePercent,
              min: 0,
              max: 20,
              divisions: 40,
              onChanged: (val) => state.updatePricingRates(
                rates.copyWith(serviceFeePercent: val),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: () {
            state.resetPricingRates();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Pricing rates reset to HikeMate defaults.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: const Text('Reset Rates to Defaults'),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _rateSlider({
    required String label,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Text(
                valueLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.forestGreen,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: AppTheme.forestGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// TAB 2: TRIPS, DESTINATIONS, IMAGES & ACTIVITIES CRUD
// ===========================================================================
class _TripsMediaTab extends StatelessWidget {
  final HikeState state;
  const _TripsMediaTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final hikes = state.allHikes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showTripEditorSheet(context, state, null),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add New Destination / Trip'),
          ),
        ),
        const SizedBox(height: 14),
        ...hikes.map((hike) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HikeImage(
                      imageUrl: hike.imageUrl,
                      title: hike.title,
                      width: 72,
                      height: 72,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hike.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Trail: ${hike.distanceKm} km • Road: ${hike.roadDistanceKm} km',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              DifficultyBadge(
                                  difficulty: hike.difficulty, compact: true),
                              const SizedBox(width: 8),
                              Text(
                                '${hike.gallery.length} photos • ${hike.activities.length} activities',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _actionChip(
                      icon: Icons.edit_outlined,
                      label: 'Edit Trip',
                      onTap: () => _showTripEditorSheet(context, state, hike),
                    ),
                    _actionChip(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery (${hike.gallery.length})',
                      onTap: () => _showGalleryManagerSheet(context, state, hike),
                    ),
                    _actionChip(
                      icon: Icons.local_activity_outlined,
                      label: 'Activities (${hike.activities.length})',
                      onTap: () =>
                          _showActivitiesManagerSheet(context, state, hike),
                    ),
                    _actionChip(
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      isDestructive: true,
                      onTap: () {
                        state.deleteHike(hike.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Deleted "${hike.title}".'),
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
        }),
      ],
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? AppTheme.crimsonAlert : AppTheme.forestGreen;
    final bg = isDestructive ? AppTheme.crimsonLight : AppTheme.sageGreen;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTripEditorSheet(
    BuildContext context,
    HikeState state,
    Hike? existing,
  ) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final taglineCtrl = TextEditingController(text: existing?.tagline ?? '');
    final locationCtrl = TextEditingController(text: existing?.location ?? '');
    final regionCtrl =
        TextEditingController(text: existing?.region ?? 'Margalla Hills');
    final trailKmCtrl = TextEditingController(
        text: existing != null ? existing.distanceKm.toString() : '6.0');
    final roadKmCtrl = TextEditingController(
        text: existing != null ? existing.roadDistanceKm.toString() : '25.0');
    final elevCtrl = TextEditingController(
        text: existing != null ? existing.elevationGainMeters.toString() : '500');
    final durationCtrl =
        TextEditingController(text: existing?.durationText ?? '4.0 Hours');
    final daysCtrl = TextEditingController(
        text: existing != null ? existing.durationDays.toString() : '1');
    final nightsCtrl = TextEditingController(
        text: existing != null ? existing.nights.toString() : '0');
    final mealsCtrl = TextEditingController(
        text: existing != null ? existing.mealsCount.toString() : '1');
    final slotsCtrl = TextEditingController(
        text: existing != null ? existing.maxSlots.toString() : '20');
    final travelInfoCtrl = TextEditingController(
        text: existing?.travelInfo ??
            'Accessible by paved road from central Islamabad.');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    HikeDifficulty difficulty = existing?.difficulty ?? HikeDifficulty.moderate;
    VehicleType vehicle = existing?.recommendedVehicle ?? VehicleType.hiace;
    bool isFeatured = existing?.isFeatured ?? false;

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
                    existing == null
                        ? 'Create New Trip / Destination'
                        : 'Edit "${existing.title}"',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Trip Title'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: taglineCtrl,
                    decoration: const InputDecoration(labelText: 'Tagline'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: locationCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Location'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: regionCtrl,
                          decoration: const InputDecoration(labelText: 'Region'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: trailKmCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Trail Dist (km)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: roadKmCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Road Dist (km)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: elevCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Elevation (m)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: durationCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Duration Label'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: daysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Days'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: nightsCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Nights'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: mealsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Meals'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: slotsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Slots'),
                        ),
                      ),
                    ],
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
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => difficulty = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<VehicleType>(
                          initialValue: vehicle,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Best Vehicle'),
                          items: VehicleType.values
                              .map((vt) => DropdownMenuItem(
                                    value: vt,
                                    child: Text(vt.shortLabel,
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => vehicle = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: travelInfoCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Travel Information'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isFeatured,
                    activeThumbColor: AppTheme.forestGreen,
                    onChanged: (v) => setSheetState(() => isFeatured = v),
                    title: const Text(
                      'Feature on Home Screen',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        final trailKm =
                            double.tryParse(trailKmCtrl.text.trim()) ?? 6.0;
                        final roadKm =
                            double.tryParse(roadKmCtrl.text.trim()) ?? 25.0;
                        final updated = Hike(
                          id: existing?.id ??
                              'hike-${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          tagline: taglineCtrl.text.trim().isEmpty
                              ? 'Curated mountain adventure'
                              : taglineCtrl.text.trim(),
                          location: locationCtrl.text.trim().isEmpty
                              ? 'Northern Pakistan'
                              : locationCtrl.text.trim(),
                          region: regionCtrl.text.trim().isEmpty
                              ? 'Margalla Hills'
                              : regionCtrl.text.trim(),
                          difficulty: difficulty,
                          distanceKm: trailKm,
                          roadDistanceKm: roadKm,
                          elevationGainMeters:
                              int.tryParse(elevCtrl.text.trim()) ?? 500,
                          altitudeMeters: existing?.altitudeMeters ?? 1800,
                          durationText: durationCtrl.text.trim().isEmpty
                              ? '4.0 Hours'
                              : durationCtrl.text.trim(),
                          durationDays:
                              (int.tryParse(daysCtrl.text.trim()) ?? 1)
                                  .clamp(1, 30),
                          nights: (int.tryParse(nightsCtrl.text.trim()) ?? 0)
                              .clamp(0, 29),
                          mealsCount:
                              (int.tryParse(mealsCtrl.text.trim()) ?? 1)
                                  .clamp(0, 60),
                          bestSeason: existing?.bestSeason ?? 'Oct – Apr',
                          travelInfo: travelInfoCtrl.text.trim(),
                          recommendedVehicle: vehicle,
                          date: existing?.date ??
                              DateTime.now().add(const Duration(days: 14)),
                          meetupTime: existing?.meetupTime ?? '06:30 AM',
                          meetupPoint: existing?.meetupPoint ??
                              'F-9 Park Gate 2, Islamabad',
                          pricePkr: existing?.pricePkr ?? 3500,
                          imageUrl: existing?.imageUrl ??
                              SeedData.photoMountainRidge,
                          gallery: existing?.gallery ??
                              const [
                                GalleryPhoto(
                                  url: SeedData.photoMountainRidge,
                                  caption: 'Destination ridge panorama',
                                ),
                              ],
                          description: descCtrl.text.trim().isEmpty
                              ? 'Explore scenic mountain trails with experienced HikeMate guides.'
                              : descCtrl.text.trim(),
                          highlights: existing?.highlights ??
                              const [
                                'Guided scenic ridge ascent',
                                'Panoramic mountain overlooks',
                              ],
                          whatsIncluded: existing?.whatsIncluded ??
                              const [
                                'Certified local guide',
                                'First-aid & safety support',
                              ],
                          equipmentList: existing?.equipmentList ??
                              const ['Trail shoes', '1.5L water bottle'],
                          activities: existing?.activities ??
                              [
                                TripActivity(
                                  id: 'act-${DateTime.now().millisecondsSinceEpoch}',
                                  name: 'Guided Trail Hike',
                                  category: ActivityCategory.hiking,
                                  description:
                                      'Core guided hike led by a certified mountain lead.',
                                  durationHours: 4.0,
                                  baseRatePerPersonPkr: 500,
                                  equipmentCostPerPersonPkr: 200,
                                  guideAddonPkr: 800,
                                  isIncludedByDefault: true,
                                ),
                              ],
                          maxSlots: (int.tryParse(slotsCtrl.text.trim()) ?? 20)
                              .clamp(1, 100),
                          bookedSlots: existing?.bookedSlots ?? 0,
                          isFeatured: isFeatured,
                          organizer: existing?.organizer ??
                              const HikeOrganizer(
                                name: 'Capt. Tariq Abbasi',
                                role: 'Margalla Trail Master',
                                rating: 4.9,
                                hikesLed: 142,
                                contact: '+92 300 5551234',
                                avatarInitials: 'TA',
                              ),
                        );
                        if (existing == null) {
                          state.addHike(updated);
                        } else {
                          state.updateHike(updated);
                        }
                        Navigator.of(ctx).pop();
                      },
                      child: Text(
                        existing == null ? 'Create Destination' : 'Save Changes',
                      ),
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

  void _showGalleryManagerSheet(
      BuildContext context, HikeState state, Hike hike) {
    final captionCtrl = TextEditingController();
    final urlCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final liveHike = state.findHikeById(hike.id) ?? hike;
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
                    'Manage Gallery • ${liveHike.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(liveHike.gallery.length, (i) {
                    final g = liveHike.gallery[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: HikeImage(
                        imageUrl: g.url,
                        title: g.caption,
                        width: 56,
                        height: 44,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      title: Text(
                        g.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppTheme.crimsonAlert, size: 20),
                        onPressed: liveHike.gallery.length <= 1
                            ? null
                            : () {
                                state.removeGalleryPhoto(liveHike.id, i);
                                setSheetState(() {});
                              },
                      ),
                    );
                  }),
                  const Divider(height: 20),
                  const Text(
                    'Quick-Add Curated Photo',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 60,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: SeedData.curatedStockPhotos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final p = SeedData.curatedStockPhotos[idx];
                        return GestureDetector(
                          onTap: () {
                            state.addGalleryPhoto(liveHike.id, p);
                            setSheetState(() {});
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: HikeImage(
                              imageUrl: p.url,
                              title: p.caption,
                              width: 82,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Or paste custom Image URL'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: captionCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Photo Caption'),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final url = urlCtrl.text.trim();
                        if (url.isEmpty) return;
                        state.addGalleryPhoto(
                          liveHike.id,
                          GalleryPhoto(
                            url: url,
                            caption: captionCtrl.text.trim().isEmpty
                                ? liveHike.title
                                : captionCtrl.text.trim(),
                          ),
                        );
                        urlCtrl.clear();
                        captionCtrl.clear();
                        setSheetState(() {});
                      },
                      child: const Text('Add Custom Photo'),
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

  void _showActivitiesManagerSheet(
      BuildContext context, HikeState state, Hike hike) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final hrsCtrl = TextEditingController(text: '2.0');
    final rateCtrl = TextEditingController(text: '450');
    final equipCtrl = TextEditingController(text: '200');
    final guideCtrl = TextEditingController(text: '500');
    ActivityCategory category = ActivityCategory.bonfire;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final liveHike = state.findHikeById(hike.id) ?? hike;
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
                    'Activities • ${liveHike.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...liveHike.activities.map(
                    (act) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(act.category.icon,
                          color: AppTheme.forestGreen),
                      title: Text(act.name,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${act.durationHours}h • PKR ${act.baseRatePerPersonPkr}/pax • Gear PKR ${act.equipmentCostPerPersonPkr}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppTheme.crimsonAlert, size: 20),
                        onPressed: () {
                          state.removeActivityFromHike(liveHike.id, act.id);
                          setSheetState(() {});
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  const Text(
                    'Add New Activity',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Activity Name'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<ActivityCategory>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: ActivityCategory.values
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hrsCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(labelText: 'Hours'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: rateCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Base/pax'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: equipCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Gear/pax'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: guideCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Guide+'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        state.addActivityToHike(
                          liveHike.id,
                          TripActivity(
                            id: 'act-${DateTime.now().millisecondsSinceEpoch}',
                            name: name,
                            category: category,
                            description: descCtrl.text.trim().isEmpty
                                ? 'Guided destination experience.'
                                : descCtrl.text.trim(),
                            durationHours:
                                double.tryParse(hrsCtrl.text.trim()) ?? 2.0,
                            baseRatePerPersonPkr:
                                int.tryParse(rateCtrl.text.trim()) ?? 450,
                            equipmentCostPerPersonPkr:
                                int.tryParse(equipCtrl.text.trim()) ?? 0,
                            guideAddonPkr:
                                int.tryParse(guideCtrl.text.trim()) ?? 0,
                          ),
                        );
                        nameCtrl.clear();
                        descCtrl.clear();
                        setSheetState(() {});
                      },
                      child: const Text('Add Activity'),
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

// ===========================================================================
// TAB 3: COMMUNITIES MANAGEMENT
// ===========================================================================
class _CommunitiesAdminTab extends StatelessWidget {
  final HikeState state;
  const _CommunitiesAdminTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final communities = state.communities;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showCommunityEditor(context, state, null),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create New Community'),
          ),
        ),
        const SizedBox(height: 14),
        ...communities.map((c) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                HikeImage(
                  imageUrl: c.coverImageUrl,
                  title: c.name,
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${c.category.shortLabel} • ${c.memberCount} members',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      Text(
                        '${c.posts.length} posts • ${c.upcomingTrips.length} trips',
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined,
                      color: AppTheme.forestGreen, size: 20),
                  onPressed: () => _showCommunityEditor(context, state, c),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.crimsonAlert, size: 20),
                  onPressed: () => state.deleteCommunity(c.id),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showCommunityEditor(
    BuildContext context,
    HikeState state,
    HikingCommunity? existing,
  ) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final taglineCtrl = TextEditingController(text: existing?.tagline ?? '');
    final locCtrl =
        TextEditingController(text: existing?.location ?? 'Islamabad');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    CommunityCategory category =
        existing?.category ?? CommunityCategory.beginnerHikers;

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
                    existing == null ? 'New Community' : 'Edit Community',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Community Name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: taglineCtrl,
                    decoration: const InputDecoration(labelText: 'Tagline'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<CommunityCategory>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: CommunityCategory.values
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: locCtrl,
                    decoration: const InputDecoration(labelText: 'Location'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        if (existing == null) {
                          state.createCommunity(
                            name: name,
                            tagline: taglineCtrl.text.trim().isEmpty
                                ? 'Exploring Pakistan trails together'
                                : taglineCtrl.text.trim(),
                            description: descCtrl.text.trim().isEmpty
                                ? 'Community managed via HikeMate Admin Dashboard.'
                                : descCtrl.text.trim(),
                            category: category,
                            location: locCtrl.text.trim(),
                            coverImageUrl: SeedData.photoForestTrail,
                          );
                        } else {
                          state.updateCommunity(
                            HikingCommunity(
                              id: existing.id,
                              name: name,
                              tagline: taglineCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              category: category,
                              coverImageUrl: existing.coverImageUrl,
                              location: locCtrl.text.trim(),
                              leadName: existing.leadName,
                              leadInitials: existing.leadInitials,
                              memberCount: existing.memberCount,
                              isJoined: existing.isJoined,
                              posts: existing.posts,
                              upcomingTrips: existing.upcomingTrips,
                            ),
                          );
                        }
                        Navigator.of(ctx).pop();
                      },
                      child: Text(
                        existing == null ? 'Create Group' : 'Save Changes',
                      ),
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

// ===========================================================================
// TAB 4: PLATFORM OVERVIEW & BOOKINGS
// ===========================================================================
class _OverviewTab extends StatelessWidget {
  final HikeState state;
  const _OverviewTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final totalMembers =
        state.communities.fold<int>(0, (sum, c) => sum + c.memberCount);
    final totalRevenue = state.bookings.values
        .fold<int>(0, (sum, b) => sum + b.breakdown.totalPkr);
    final avgPerPerson = state.allHikes.isEmpty
        ? 0
        : (state.allHikes
                    .fold<int>(0, (s, h) => s + state.dynamicPerPersonEstimate(h)) /
                state.allHikes.length)
            .round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            _kpiCard('Destinations', '${state.allHikes.length}',
                Icons.terrain_rounded, AppTheme.forestGreen),
            const SizedBox(width: 10),
            _kpiCard('Communities', '${state.communities.length}',
                Icons.groups_rounded, AppTheme.mintAccent),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _kpiCard('Members', '$totalMembers', Icons.people_outline_rounded,
                AppTheme.forestGreenLight),
            const SizedBox(width: 10),
            _kpiCard('Active Bookings', '${state.bookings.length}',
                Icons.confirmation_number_outlined, AppTheme.earthAmber),
          ],
        ),
        const SizedBox(height: 10),
        _kpiCardWide(
          state.isFirebaseConnected
              ? 'Booking Revenue (Synced with Firestore)'
              : 'Booking Revenue (Local Fallback)',
          PriceBreakdown.formatPkr(totalRevenue),
          'Avg dynamic trip estimate: ${PriceBreakdown.formatPkr(avgPerPerson)} / person',
        ),
        const SizedBox(height: 14),
        // Firebase Cloud Sync Control Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: state.isFirebaseConnected
                      ? AppTheme.sageGreen
                      : AppTheme.amberLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  state.isFirebaseConnected
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_sync_rounded,
                  size: 20,
                  color: state.isFirebaseConnected
                      ? AppTheme.forestGreen
                      : AppTheme.earthAmber,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.isFirebaseConnected
                          ? 'Cloud Firestore Connected'
                          : 'Running in Local Fallback Mode',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      state.lastSyncError ??
                          'Project mad-app-10f70 • Trips, rates & communities sync automatically.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: state.isSyncingCloud
                    ? null
                    : () async {
                        await state.seedCloudSampleData();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                state.isFirebaseConnected
                                    ? 'Sample data synced to Cloud Firestore!'
                                    : (state.lastSyncError ??
                                        'Could not reach Firestore. Keeping local data.'),
                              ),
                              duration: const Duration(seconds: 3),
                              persist: false,
                            ),
                          );
                      },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                ),
                child: Text(state.isSyncingCloud ? 'Syncing...' : 'Sync / Seed'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Confirmed Bookings',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (state.bookings.isEmpty)
          const Text(
            'No bookings recorded yet.',
            style: TextStyle(color: AppTheme.textSecondary),
          )
        else
          ...state.bookings.values.map((b) {
            final hike = state.findHikeById(b.hikeId);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded,
                      color: AppTheme.forestGreen, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hike?.title ?? b.hikeId,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${b.configuration.participants} pax • ${b.configuration.vehicleType.shortLabel} • ${b.configuration.selectedActivityIds.length} activities',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    b.breakdown.formattedTotal,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.forestGreenDark,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      ),
    );
  }

  Widget _kpiCardWide(String title, String value, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.forestGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
