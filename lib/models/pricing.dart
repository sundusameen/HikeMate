import 'package:flutter/material.dart';

enum VehicleType {
  sedan,
  suv,
  hiace,
  coaster,
  jeep4x4;

  String get label {
    switch (this) {
      case VehicleType.sedan:
        return 'Sedan';
      case VehicleType.suv:
        return 'SUV (Prado/Fortuner)';
      case VehicleType.hiace:
        return 'Toyota Hiace';
      case VehicleType.coaster:
        return 'AC Coaster';
      case VehicleType.jeep4x4:
        return '4x4 Mountain Jeep';
    }
  }

  String get shortLabel {
    switch (this) {
      case VehicleType.sedan:
        return 'Sedan';
      case VehicleType.suv:
        return 'SUV';
      case VehicleType.hiace:
        return 'Hiace';
      case VehicleType.coaster:
        return 'Coaster';
      case VehicleType.jeep4x4:
        return '4x4 Jeep';
    }
  }

  int get capacity {
    switch (this) {
      case VehicleType.sedan:
        return 4;
      case VehicleType.suv:
        return 6;
      case VehicleType.hiace:
        return 14;
      case VehicleType.coaster:
        return 25;
      case VehicleType.jeep4x4:
        return 6;
    }
  }

  String get subtitle {
    switch (this) {
      case VehicleType.sedan:
        return 'Up to 4 hikers • Paved roads';
      case VehicleType.suv:
        return 'Up to 6 hikers • Hill comfort';
      case VehicleType.hiace:
        return 'Up to 14 hikers • Group van';
      case VehicleType.coaster:
        return 'Up to 25 hikers • Large group';
      case VehicleType.jeep4x4:
        return 'Up to 6 hikers • Rough tracks';
    }
  }

  IconData get icon {
    switch (this) {
      case VehicleType.sedan:
        return Icons.directions_car_rounded;
      case VehicleType.suv:
        return Icons.airport_shuttle_outlined;
      case VehicleType.hiace:
        return Icons.airport_shuttle_rounded;
      case VehicleType.coaster:
        return Icons.directions_bus_rounded;
      case VehicleType.jeep4x4:
        return Icons.terrain_rounded;
    }
  }
}

enum ActivityCategory {
  hiking,
  camping,
  bonfire,
  sightseeing,
  photography,
  stargazing;

  String get label {
    switch (this) {
      case ActivityCategory.hiking:
        return 'Hiking';
      case ActivityCategory.camping:
        return 'Camping';
      case ActivityCategory.bonfire:
        return 'Bonfire';
      case ActivityCategory.sightseeing:
        return 'Sightseeing';
      case ActivityCategory.photography:
        return 'Photography';
      case ActivityCategory.stargazing:
        return 'Stargazing';
    }
  }

  IconData get icon {
    switch (this) {
      case ActivityCategory.hiking:
        return Icons.hiking_rounded;
      case ActivityCategory.camping:
        return Icons.cabin_rounded;
      case ActivityCategory.bonfire:
        return Icons.local_fire_department_rounded;
      case ActivityCategory.sightseeing:
        return Icons.landscape_rounded;
      case ActivityCategory.photography:
        return Icons.photo_camera_outlined;
      case ActivityCategory.stargazing:
        return Icons.nights_stay_rounded;
    }
  }
}

class TripActivity {
  final String id;
  final String name;
  final ActivityCategory category;
  final String description;
  final double durationHours;
  final int baseRatePerPersonPkr;
  final int equipmentCostPerPersonPkr;
  final int guideAddonPkr;
  final bool isIncludedByDefault;

  const TripActivity({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.durationHours,
    required this.baseRatePerPersonPkr,
    this.equipmentCostPerPersonPkr = 0,
    this.guideAddonPkr = 0,
    this.isIncludedByDefault = false,
  });

  /// Dynamic activity price factoring duration, equipment, guides, and participants.
  int calculateTotalPkr({
    required int participants,
    required PricingRates rates,
    required bool includeEquipment,
    required int guidesCount,
  }) {
    final safeParticipants = participants < 1 ? 1 : participants;
    final durationFactor =
        (0.75 + (durationHours * 0.12)).clamp(0.75, 2.2) *
        rates.activityDurationMultiplier;
    final perPersonBase = (baseRatePerPersonPkr * durationFactor).round();
    final equipCost =
        includeEquipment ? equipmentCostPerPersonPkr * safeParticipants : 0;
    final guideCost = guidesCount > 0 ? guideAddonPkr * guidesCount : 0;
    return (perPersonBase * safeParticipants) + equipCost + guideCost;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category.name,
        'description': description,
        'durationHours': durationHours,
        'baseRatePerPersonPkr': baseRatePerPersonPkr,
        'equipmentCostPerPersonPkr': equipmentCostPerPersonPkr,
        'guideAddonPkr': guideAddonPkr,
        'isIncludedByDefault': isIncludedByDefault,
      };

  factory TripActivity.fromMap(Map<String, dynamic> map) {
    final catName = map['category'] as String? ?? 'hiking';
    final category = ActivityCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => ActivityCategory.hiking,
    );
    return TripActivity(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'Activity',
      category: category,
      description: map['description'] as String? ?? '',
      durationHours: (map['durationHours'] as num?)?.toDouble() ?? 1.0,
      baseRatePerPersonPkr: (map['baseRatePerPersonPkr'] as num?)?.toInt() ?? 0,
      equipmentCostPerPersonPkr:
          (map['equipmentCostPerPersonPkr'] as num?)?.toInt() ?? 0,
      guideAddonPkr: (map['guideAddonPkr'] as num?)?.toInt() ?? 0,
      isIncludedByDefault: map['isIncludedByDefault'] as bool? ?? false,
    );
  }
}

class PricingRates {
  final Map<VehicleType, double> vehicleRatePerKm;
  final int accommodationPerNightPkr;
  final int mealRatePerPersonPkr;
  final int guideDayRatePkr;
  final int equipmentPackagePerPersonPkr;
  final double activityDurationMultiplier;
  final double serviceFeePercent;

  const PricingRates({
    required this.vehicleRatePerKm,
    required this.accommodationPerNightPkr,
    required this.mealRatePerPersonPkr,
    required this.guideDayRatePkr,
    required this.equipmentPackagePerPersonPkr,
    required this.activityDurationMultiplier,
    required this.serviceFeePercent,
  });

  factory PricingRates.defaults() {
    return const PricingRates(
      vehicleRatePerKm: {
        VehicleType.sedan: 22.0,
        VehicleType.suv: 36.0,
        VehicleType.hiace: 48.0,
        VehicleType.coaster: 45.0,
        VehicleType.jeep4x4: 55.0,
      },
      accommodationPerNightPkr: 2400,
      mealRatePerPersonPkr: 850,
      guideDayRatePkr: 4200,
      equipmentPackagePerPersonPkr: 1100,
      activityDurationMultiplier: 1.0,
      serviceFeePercent: 8.0,
    );
  }

  double rateForVehicle(VehicleType type) {
    return vehicleRatePerKm[type] ?? 40.0;
  }

  PricingRates copyWith({
    Map<VehicleType, double>? vehicleRatePerKm,
    int? accommodationPerNightPkr,
    int? mealRatePerPersonPkr,
    int? guideDayRatePkr,
    int? equipmentPackagePerPersonPkr,
    double? activityDurationMultiplier,
    double? serviceFeePercent,
  }) {
    return PricingRates(
      vehicleRatePerKm: vehicleRatePerKm ?? Map.from(this.vehicleRatePerKm),
      accommodationPerNightPkr:
          accommodationPerNightPkr ?? this.accommodationPerNightPkr,
      mealRatePerPersonPkr: mealRatePerPersonPkr ?? this.mealRatePerPersonPkr,
      guideDayRatePkr: guideDayRatePkr ?? this.guideDayRatePkr,
      equipmentPackagePerPersonPkr:
          equipmentPackagePerPersonPkr ?? this.equipmentPackagePerPersonPkr,
      activityDurationMultiplier:
          activityDurationMultiplier ?? this.activityDurationMultiplier,
      serviceFeePercent: serviceFeePercent ?? this.serviceFeePercent,
    );
  }

  Map<String, dynamic> toMap() => {
        'vehicleRatePerKm': {
          for (final entry in vehicleRatePerKm.entries)
            entry.key.name: entry.value,
        },
        'accommodationPerNightPkr': accommodationPerNightPkr,
        'mealRatePerPersonPkr': mealRatePerPersonPkr,
        'guideDayRatePkr': guideDayRatePkr,
        'equipmentPackagePerPersonPkr': equipmentPackagePerPersonPkr,
        'activityDurationMultiplier': activityDurationMultiplier,
        'serviceFeePercent': serviceFeePercent,
      };

  factory PricingRates.fromMap(Map<String, dynamic> map) {
    final defaults = PricingRates.defaults();
    final rawVehicleMap = map['vehicleRatePerKm'];
    final nextVehicleMap = Map<VehicleType, double>.from(defaults.vehicleRatePerKm);
    if (rawVehicleMap is Map) {
      for (final vt in VehicleType.values) {
        final val = rawVehicleMap[vt.name];
        if (val is num) {
          nextVehicleMap[vt] = val.toDouble();
        }
      }
    }
    return PricingRates(
      vehicleRatePerKm: nextVehicleMap,
      accommodationPerNightPkr:
          (map['accommodationPerNightPkr'] as num?)?.toInt() ??
              defaults.accommodationPerNightPkr,
      mealRatePerPersonPkr: (map['mealRatePerPersonPkr'] as num?)?.toInt() ??
          defaults.mealRatePerPersonPkr,
      guideDayRatePkr: (map['guideDayRatePkr'] as num?)?.toInt() ??
          defaults.guideDayRatePkr,
      equipmentPackagePerPersonPkr:
          (map['equipmentPackagePerPersonPkr'] as num?)?.toInt() ??
              defaults.equipmentPackagePerPersonPkr,
      activityDurationMultiplier:
          (map['activityDurationMultiplier'] as num?)?.toDouble() ??
              defaults.activityDurationMultiplier,
      serviceFeePercent: (map['serviceFeePercent'] as num?)?.toDouble() ??
          defaults.serviceFeePercent,
    );
  }
}

class BookingConfiguration {
  final int participants;
  final VehicleType vehicleType;
  final bool includeRoundTripTransport;
  final bool includeEquipment;
  final int guidesCount;
  final Set<String> selectedActivityIds;

  const BookingConfiguration({
    required this.participants,
    required this.vehicleType,
    this.includeRoundTripTransport = true,
    this.includeEquipment = false,
    this.guidesCount = 0,
    this.selectedActivityIds = const {},
  });

  BookingConfiguration copyWith({
    int? participants,
    VehicleType? vehicleType,
    bool? includeRoundTripTransport,
    bool? includeEquipment,
    int? guidesCount,
    Set<String>? selectedActivityIds,
  }) {
    return BookingConfiguration(
      participants: participants ?? this.participants,
      vehicleType: vehicleType ?? this.vehicleType,
      includeRoundTripTransport:
          includeRoundTripTransport ?? this.includeRoundTripTransport,
      includeEquipment: includeEquipment ?? this.includeEquipment,
      guidesCount: guidesCount ?? this.guidesCount,
      selectedActivityIds:
          selectedActivityIds ?? Set<String>.from(this.selectedActivityIds),
    );
  }

  Map<String, dynamic> toMap() => {
        'participants': participants,
        'vehicleType': vehicleType.name,
        'includeRoundTripTransport': includeRoundTripTransport,
        'includeEquipment': includeEquipment,
        'guidesCount': guidesCount,
        'selectedActivityIds': selectedActivityIds.toList(),
      };

  factory BookingConfiguration.fromMap(Map<String, dynamic> map) {
    final vtName = map['vehicleType'] as String? ?? VehicleType.hiace.name;
    final vehicleType = VehicleType.values.firstWhere(
      (v) => v.name == vtName,
      orElse: () => VehicleType.hiace,
    );
    final rawIds = map['selectedActivityIds'];
    return BookingConfiguration(
      participants: (map['participants'] as num?)?.toInt() ?? 1,
      vehicleType: vehicleType,
      includeRoundTripTransport:
          map['includeRoundTripTransport'] as bool? ?? true,
      includeEquipment: map['includeEquipment'] as bool? ?? false,
      guidesCount: (map['guidesCount'] as num?)?.toInt() ?? 0,
      selectedActivityIds: rawIds is List
          ? rawIds.map((e) => e.toString()).toSet()
          : <String>{},
    );
  }
}

class PriceBreakdown {
  final int transportationPkr;
  final int accommodationPkr;
  final int mealsPkr;
  final int guidesPkr;
  final int equipmentPkr;
  final int activitiesPkr;
  final int serviceFeePkr;
  final int totalPkr;
  final int participants;
  final int vehiclesNeeded;
  final double roadDistanceBillableKm;
  final double vehicleRatePerKm;
  final double serviceFeePercent;

  const PriceBreakdown({
    required this.transportationPkr,
    required this.accommodationPkr,
    required this.mealsPkr,
    required this.guidesPkr,
    required this.equipmentPkr,
    required this.activitiesPkr,
    required this.serviceFeePkr,
    required this.totalPkr,
    required this.participants,
    required this.vehiclesNeeded,
    required this.roadDistanceBillableKm,
    required this.vehicleRatePerKm,
    required this.serviceFeePercent,
  });

  int get subtotalPkr =>
      transportationPkr +
      accommodationPkr +
      mealsPkr +
      guidesPkr +
      equipmentPkr +
      activitiesPkr;

  int get perPersonPkr =>
      (totalPkr / (participants < 1 ? 1 : participants)).round();

  static String formatPkr(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return 'PKR $formatted';
  }

  String get formattedTotal => formatPkr(totalPkr);
  String get formattedPerPerson => formatPkr(perPersonPkr);

  /// Calculates:
  /// Total Price = Transportation + Accommodation + Meals + Guides + Equipment + Activities + Service Fee
  static PriceBreakdown calculate({
    required double roadDistanceKm,
    required int durationDays,
    required int nights,
    required int mealsCount,
    required List<TripActivity> activities,
    required BookingConfiguration config,
    required PricingRates rates,
  }) {
    final pax = config.participants < 1 ? 1 : config.participants;
    final days = durationDays < 1 ? 1 : durationDays;
    final guides = config.guidesCount < 0 ? 0 : config.guidesCount;

    // Transportation uses ONLY road distance (never hiking trail distance)
    final vehiclesNeeded = config.includeRoundTripTransport
        ? ((pax + config.vehicleType.capacity - 1) ~/
            config.vehicleType.capacity)
        : 0;
    final billableRoadKm =
        config.includeRoundTripTransport ? roadDistanceKm * 2 : 0.0;
    final ratePerKm = rates.rateForVehicle(config.vehicleType);
    final transportationPkr = config.includeRoundTripTransport
        ? (billableRoadKm * ratePerKm * vehiclesNeeded).round()
        : 0;

    // Accommodation
    final accommodationPkr =
        nights > 0 ? nights * rates.accommodationPerNightPkr * pax : 0;

    // Meals
    final mealsPkr = mealsCount * rates.mealRatePerPersonPkr * pax;

    // Guides
    final guidesPkr = guides * days * rates.guideDayRatePkr;

    // Equipment package (base trip gear)
    final equipmentPkr =
        config.includeEquipment ? rates.equipmentPackagePerPersonPkr * pax : 0;

    // Dynamic Activities
    int activitiesPkr = 0;
    for (final activity in activities) {
      if (config.selectedActivityIds.contains(activity.id)) {
        activitiesPkr += activity.calculateTotalPkr(
          participants: pax,
          rates: rates,
          includeEquipment: config.includeEquipment,
          guidesCount: guides,
        );
      }
    }

    final subtotal = transportationPkr +
        accommodationPkr +
        mealsPkr +
        guidesPkr +
        equipmentPkr +
        activitiesPkr;

    final serviceFeePkr = (subtotal * (rates.serviceFeePercent / 100.0)).round();
    final totalPkr = subtotal + serviceFeePkr;

    return PriceBreakdown(
      transportationPkr: transportationPkr,
      accommodationPkr: accommodationPkr,
      mealsPkr: mealsPkr,
      guidesPkr: guidesPkr,
      equipmentPkr: equipmentPkr,
      activitiesPkr: activitiesPkr,
      serviceFeePkr: serviceFeePkr,
      totalPkr: totalPkr,
      participants: pax,
      vehiclesNeeded: vehiclesNeeded,
      roadDistanceBillableKm: billableRoadKm,
      vehicleRatePerKm: ratePerKm,
      serviceFeePercent: rates.serviceFeePercent,
    );
  }

  Map<String, dynamic> toMap() => {
        'transportationPkr': transportationPkr,
        'accommodationPkr': accommodationPkr,
        'mealsPkr': mealsPkr,
        'guidesPkr': guidesPkr,
        'equipmentPkr': equipmentPkr,
        'activitiesPkr': activitiesPkr,
        'serviceFeePkr': serviceFeePkr,
        'totalPkr': totalPkr,
        'participants': participants,
        'vehiclesNeeded': vehiclesNeeded,
        'roadDistanceBillableKm': roadDistanceBillableKm,
        'vehicleRatePerKm': vehicleRatePerKm,
        'serviceFeePercent': serviceFeePercent,
      };

  factory PriceBreakdown.fromMap(Map<String, dynamic> map) {
    return PriceBreakdown(
      transportationPkr: (map['transportationPkr'] as num?)?.toInt() ?? 0,
      accommodationPkr: (map['accommodationPkr'] as num?)?.toInt() ?? 0,
      mealsPkr: (map['mealsPkr'] as num?)?.toInt() ?? 0,
      guidesPkr: (map['guidesPkr'] as num?)?.toInt() ?? 0,
      equipmentPkr: (map['equipmentPkr'] as num?)?.toInt() ?? 0,
      activitiesPkr: (map['activitiesPkr'] as num?)?.toInt() ?? 0,
      serviceFeePkr: (map['serviceFeePkr'] as num?)?.toInt() ?? 0,
      totalPkr: (map['totalPkr'] as num?)?.toInt() ?? 0,
      participants: (map['participants'] as num?)?.toInt() ?? 1,
      vehiclesNeeded: (map['vehiclesNeeded'] as num?)?.toInt() ?? 0,
      roadDistanceBillableKm:
          (map['roadDistanceBillableKm'] as num?)?.toDouble() ?? 0,
      vehicleRatePerKm: (map['vehicleRatePerKm'] as num?)?.toDouble() ?? 0,
      serviceFeePercent: (map['serviceFeePercent'] as num?)?.toDouble() ?? 0,
    );
  }
}

class TripBooking {
  final String hikeId;
  final DateTime bookedAt;
  final BookingConfiguration configuration;
  final PriceBreakdown breakdown;

  const TripBooking({
    required this.hikeId,
    required this.bookedAt,
    required this.configuration,
    required this.breakdown,
  });

  Map<String, dynamic> toMap() => {
        'hikeId': hikeId,
        'bookedAt': bookedAt.toIso8601String(),
        'configuration': configuration.toMap(),
        'breakdown': breakdown.toMap(),
      };

  factory TripBooking.fromMap(Map<String, dynamic> map) {
    return TripBooking(
      hikeId: map['hikeId'] as String? ?? '',
      bookedAt: DateTime.tryParse(map['bookedAt'] as String? ?? '') ??
          DateTime.now(),
      configuration: BookingConfiguration.fromMap(
        Map<String, dynamic>.from(map['configuration'] as Map? ?? const {}),
      ),
      breakdown: PriceBreakdown.fromMap(
        Map<String, dynamic>.from(map['breakdown'] as Map? ?? const {}),
      ),
    );
  }
}
