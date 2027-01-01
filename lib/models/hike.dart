import 'pricing.dart';

enum HikeDifficulty {
  easy,
  moderate,
  difficult;

  String get label {
    switch (this) {
      case HikeDifficulty.easy:
        return 'Easy';
      case HikeDifficulty.moderate:
        return 'Moderate';
      case HikeDifficulty.difficult:
        return 'Difficult';
    }
  }
}

class GalleryPhoto {
  final String url;
  final String caption;

  const GalleryPhoto({
    required this.url,
    required this.caption,
  });

  Map<String, dynamic> toMap() => {
        'url': url,
        'caption': caption,
      };

  factory GalleryPhoto.fromMap(Map<String, dynamic> map) => GalleryPhoto(
        url: map['url'] as String? ?? '',
        caption: map['caption'] as String? ?? '',
      );
}

class HikeOrganizer {
  final String name;
  final String role;
  final double rating;
  final int hikesLed;
  final String contact;
  final String avatarInitials;

  const HikeOrganizer({
    required this.name,
    required this.role,
    required this.rating,
    required this.hikesLed,
    required this.contact,
    required this.avatarInitials,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'role': role,
        'rating': rating,
        'hikesLed': hikesLed,
        'contact': contact,
        'avatarInitials': avatarInitials,
      };

  factory HikeOrganizer.fromMap(Map<String, dynamic> map) => HikeOrganizer(
        name: map['name'] as String? ?? 'HikeMate Guide',
        role: map['role'] as String? ?? 'Certified Trail Lead',
        rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
        hikesLed: (map['hikesLed'] as num?)?.toInt() ?? 10,
        contact: map['contact'] as String? ?? '',
        avatarInitials: map['avatarInitials'] as String? ?? 'HM',
      );
}

class Hike {
  final String id;
  final String title;
  final String tagline;
  final String location;
  final String region;
  final HikeDifficulty difficulty;

  /// Hiking trail distance on foot (separate from road distance).
  final double distanceKm;

  /// One-way road distance from Islamabad departure hub (separate from trail distance).
  final double roadDistanceKm;

  final int elevationGainMeters;
  final int altitudeMeters;
  final String durationText;
  final int durationDays;
  final int nights;
  final int mealsCount;
  final String bestSeason;
  final String travelInfo;
  final VehicleType recommendedVehicle;
  final DateTime date;
  final String meetupTime;
  final String meetupPoint;
  final int pricePkr;
  final String imageUrl;
  final List<GalleryPhoto> gallery;
  final String description;
  final List<String> highlights;
  final List<String> whatsIncluded;
  final List<String> equipmentList;
  final List<TripActivity> activities;
  final int maxSlots;
  int bookedSlots;
  final bool isFeatured;
  final HikeOrganizer organizer;

  Hike({
    required this.id,
    required this.title,
    required this.tagline,
    required this.location,
    required this.region,
    required this.difficulty,
    required this.distanceKm,
    this.roadDistanceKm = 0,
    required this.elevationGainMeters,
    this.altitudeMeters = 1200,
    required this.durationText,
    this.durationDays = 1,
    this.nights = 0,
    this.mealsCount = 1,
    this.bestSeason = 'Oct – Apr',
    this.travelInfo = 'Accessible via paved road from central Islamabad.',
    this.recommendedVehicle = VehicleType.hiace,
    required this.date,
    required this.meetupTime,
    required this.meetupPoint,
    required this.pricePkr,
    required this.imageUrl,
    List<GalleryPhoto>? gallery,
    required this.description,
    required this.highlights,
    required this.whatsIncluded,
    this.equipmentList = const [],
    this.activities = const [],
    required this.maxSlots,
    required this.bookedSlots,
    this.isFeatured = false,
    required this.organizer,
  }) : gallery = gallery ?? [GalleryPhoto(url: imageUrl, caption: title)];

  int get availableSlots => (maxSlots - bookedSlots).clamp(0, maxSlots);
  bool get isSoldOut => availableSlots <= 0;

  Set<ActivityCategory> get activityCategories =>
      activities.map((a) => a.category).toSet();

  String get formattedPrice => PriceBreakdown.formatPkr(pricePkr);

  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'tagline': tagline,
        'location': location,
        'region': region,
        'difficulty': difficulty.name,
        'distanceKm': distanceKm,
        'roadDistanceKm': roadDistanceKm,
        'elevationGainMeters': elevationGainMeters,
        'altitudeMeters': altitudeMeters,
        'durationText': durationText,
        'durationDays': durationDays,
        'nights': nights,
        'mealsCount': mealsCount,
        'bestSeason': bestSeason,
        'travelInfo': travelInfo,
        'recommendedVehicle': recommendedVehicle.name,
        'date': date.toIso8601String(),
        'meetupTime': meetupTime,
        'meetupPoint': meetupPoint,
        'pricePkr': pricePkr,
        'imageUrl': imageUrl,
        'gallery': gallery.map((g) => g.toMap()).toList(),
        'description': description,
        'highlights': highlights,
        'whatsIncluded': whatsIncluded,
        'equipmentList': equipmentList,
        'activities': activities.map((a) => a.toMap()).toList(),
        'maxSlots': maxSlots,
        'bookedSlots': bookedSlots,
        'isFeatured': isFeatured,
        'organizer': organizer.toMap(),
      };

  factory Hike.fromMap(Map<String, dynamic> map, {String? docId}) {
    final diffName = map['difficulty'] as String? ?? HikeDifficulty.moderate.name;
    final difficulty = HikeDifficulty.values.firstWhere(
      (d) => d.name == diffName,
      orElse: () => HikeDifficulty.moderate,
    );
    final vtName = map['recommendedVehicle'] as String? ?? VehicleType.hiace.name;
    final recommendedVehicle = VehicleType.values.firstWhere(
      (v) => v.name == vtName,
      orElse: () => VehicleType.hiace,
    );
    final rawGallery = map['gallery'];
    final imageUrl = map['imageUrl'] as String? ?? '';
    final gallery = rawGallery is List && rawGallery.isNotEmpty
        ? rawGallery
            .map((e) => GalleryPhoto.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList()
        : [GalleryPhoto(url: imageUrl, caption: map['title'] as String? ?? '')];
    final rawActivities = map['activities'];
    final activities = rawActivities is List
        ? rawActivities
            .map((e) => TripActivity.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <TripActivity>[];

    return Hike(
      id: (map['id'] as String?) ?? docId ?? '',
      title: map['title'] as String? ?? 'Untitled Trail',
      tagline: map['tagline'] as String? ?? '',
      location: map['location'] as String? ?? '',
      region: map['region'] as String? ?? 'Pakistan',
      difficulty: difficulty,
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 5.0,
      roadDistanceKm: (map['roadDistanceKm'] as num?)?.toDouble() ?? 0.0,
      elevationGainMeters: (map['elevationGainMeters'] as num?)?.toInt() ?? 0,
      altitudeMeters: (map['altitudeMeters'] as num?)?.toInt() ?? 1200,
      durationText: map['durationText'] as String? ?? '3.0 Hours',
      durationDays: (map['durationDays'] as num?)?.toInt() ?? 1,
      nights: (map['nights'] as num?)?.toInt() ?? 0,
      mealsCount: (map['mealsCount'] as num?)?.toInt() ?? 1,
      bestSeason: map['bestSeason'] as String? ?? 'Oct – Apr',
      travelInfo: map['travelInfo'] as String? ?? '',
      recommendedVehicle: recommendedVehicle,
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      meetupTime: map['meetupTime'] as String? ?? '06:30 AM',
      meetupPoint: map['meetupPoint'] as String? ?? '',
      pricePkr: (map['pricePkr'] as num?)?.toInt() ?? 0,
      imageUrl: imageUrl.isNotEmpty ? imageUrl : gallery.first.url,
      gallery: gallery,
      description: map['description'] as String? ?? '',
      highlights: (map['highlights'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      whatsIncluded:
          (map['whatsIncluded'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      equipmentList:
          (map['equipmentList'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      activities: activities,
      maxSlots: (map['maxSlots'] as num?)?.toInt() ?? 20,
      bookedSlots: (map['bookedSlots'] as num?)?.toInt() ?? 0,
      isFeatured: map['isFeatured'] as bool? ?? false,
      organizer: HikeOrganizer.fromMap(
        Map<String, dynamic>.from(map['organizer'] as Map? ?? const {}),
      ),
    );
  }
}
