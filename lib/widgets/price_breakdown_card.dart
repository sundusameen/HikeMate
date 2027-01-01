import 'package:flutter/material.dart';
import '../models/pricing.dart';
import '../theme/app_theme.dart';

class PriceBreakdownCard extends StatelessWidget {
  final PriceBreakdown breakdown;
  final double trailDistanceKm;
  final double roadDistanceKm;
  final VehicleType vehicleType;
  final bool includeTransport;
  final bool includeEquipment;
  final int guidesCount;
  final int durationDays;
  final int nights;
  final int mealsCount;
  final String title;
  final String Function(double km) formatDistance;

  const PriceBreakdownCard({
    super.key,
    required this.breakdown,
    required this.trailDistanceKm,
    required this.roadDistanceKm,
    required this.vehicleType,
    required this.includeTransport,
    required this.includeEquipment,
    required this.guidesCount,
    required this.durationDays,
    required this.nights,
    required this.mealsCount,
    required this.formatDistance,
    this.title = 'Transparent Price Breakdown',
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.sageGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 18,
                  color: AppTheme.forestGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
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
                    Text(
                      'Live calculation for ${breakdown.participants} ${breakdown.participants == 1 ? 'participant' : 'participants'}',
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
          const SizedBox(height: 12),

          // Explicit Road vs Hiking Trail distance clarity pill
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _distancePill(
                    icon: Icons.directions_car_outlined,
                    label: 'Road Distance (1-way)',
                    value: formatDistance(roadDistanceKm),
                    note: 'Used for transport',
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: AppTheme.borderSubtle,
                ),
                Expanded(
                  child: _distancePill(
                    icon: Icons.hiking_rounded,
                    label: 'Hiking Trail Distance',
                    value: formatDistance(trailDistanceKm),
                    note: 'On foot (excluded)',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _lineItem(
            label: 'Transportation',
            subtitle: includeTransport
                ? '${formatDistance(breakdown.roadDistanceBillableKm)} round-trip × PKR ${breakdown.vehicleRatePerKm.round()}/km × ${breakdown.vehiclesNeeded} ${vehicleType.shortLabel}${breakdown.participants > 1 ? ' (PKR ${(breakdown.transportationPkr / breakdown.participants).round()}/person)' : ''}'
                : 'Self-arranged transport',
            amountPkr: breakdown.transportationPkr,
          ),
          _lineItem(
            label: 'Accommodation',
            subtitle: nights > 0
                ? '$nights ${nights == 1 ? 'night' : 'nights'} × ${breakdown.participants} hikers'
                : 'Day trip (no overnight stay)',
            amountPkr: breakdown.accommodationPkr,
          ),
          _lineItem(
            label: 'Meals',
            subtitle: '$mealsCount ${mealsCount == 1 ? 'meal' : 'meals'} × ${breakdown.participants} hikers',
            amountPkr: breakdown.mealsPkr,
          ),
          _lineItem(
            label: 'Guides',
            subtitle: guidesCount > 0
                ? '$guidesCount ${guidesCount == 1 ? 'guide' : 'guides'} × $durationDays ${durationDays == 1 ? 'day' : 'days'}'
                : 'Self-guided (optional guide not added)',
            amountPkr: breakdown.guidesPkr,
          ),
          _lineItem(
            label: 'Equipment',
            subtitle: includeEquipment
                ? 'Base gear package × ${breakdown.participants} hikers'
                : 'Bringing personal gear',
            amountPkr: breakdown.equipmentPkr,
          ),
          _lineItem(
            label: 'Activities',
            subtitle: 'Dynamic by duration, gear & participants',
            amountPkr: breakdown.activitiesPkr,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: AppTheme.borderSubtle),
          ),
          _lineItem(
            label: 'Subtotal',
            subtitle: 'Before platform service fee',
            amountPkr: breakdown.subtotalPkr,
            isBold: true,
          ),
          _lineItem(
            label: 'Service Fee (${breakdown.serviceFeePercent.toStringAsFixed(breakdown.serviceFeePercent % 1 == 0 ? 0 : 1)}%)',
            subtitle: 'Support, safety coordination & permits',
            amountPkr: breakdown.serviceFeePkr,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.sageGreen,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.forestGreen.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Trip Price',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.forestGreenDark,
                      ),
                    ),
                    Text(
                      '${breakdown.formattedPerPerson} per person',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  breakdown.formattedTotal,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.forestGreenDark,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _distancePill({
    required IconData icon,
    required String label,
    required String value,
    required String note,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppTheme.forestGreen),
        const SizedBox(width: 7),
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
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                note,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lineItem({
    required String label,
    required String subtitle,
    required int amountPkr,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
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
          const SizedBox(width: 10),
          Text(
            PriceBreakdown.formatPkr(amountPkr),
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: isBold ? AppTheme.forestGreenDark : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
