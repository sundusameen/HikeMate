import 'hike.dart';
import 'pricing.dart';

enum ExperienceLevel {
  beginner,
  intermediate,
  advanced;

  String get label {
    switch (this) {
      case ExperienceLevel.beginner:
        return 'Beginner';
      case ExperienceLevel.intermediate:
        return 'Intermediate';
      case ExperienceLevel.advanced:
        return 'Advanced';
    }
  }
}

enum FitnessLevel {
  casual,
  moderate,
  athletic;

  String get label {
    switch (this) {
      case FitnessLevel.casual:
        return 'Casual Pace';
      case FitnessLevel.moderate:
        return 'Steady / Moderate';
      case FitnessLevel.athletic:
        return 'Athletic / Fast';
    }
  }
}

enum FriendStatus {
  none,
  outgoingPending,
  incomingPending,
  connected,
}

class HikingPreferences {
  final ExperienceLevel experience;
  final FitnessLevel fitness;
  final Set<ActivityCategory> interests;
  final String availability;
  final HikeDifficulty preferredDifficulty;
  final int maxBudgetPerPersonPkr;

  const HikingPreferences({
    this.experience = ExperienceLevel.intermediate,
    this.fitness = FitnessLevel.moderate,
    this.interests = const {
      ActivityCategory.hiking,
      ActivityCategory.sightseeing,
    },
    this.availability = 'Weekends',
    this.preferredDifficulty = HikeDifficulty.moderate,
    this.maxBudgetPerPersonPkr = 8000,
  });

  HikingPreferences copyWith({
    ExperienceLevel? experience,
    FitnessLevel? fitness,
    Set<ActivityCategory>? interests,
    String? availability,
    HikeDifficulty? preferredDifficulty,
    int? maxBudgetPerPersonPkr,
  }) {
    return HikingPreferences(
      experience: experience ?? this.experience,
      fitness: fitness ?? this.fitness,
      interests: interests ?? Set<ActivityCategory>.from(this.interests),
      availability: availability ?? this.availability,
      preferredDifficulty: preferredDifficulty ?? this.preferredDifficulty,
      maxBudgetPerPersonPkr:
          maxBudgetPerPersonPkr ?? this.maxBudgetPerPersonPkr,
    );
  }

  Map<String, dynamic> toMap() => {
        'experience': experience.name,
        'fitness': fitness.name,
        'interests': interests.map((e) => e.name).toList(),
        'availability': availability,
        'preferredDifficulty': preferredDifficulty.name,
        'maxBudgetPerPersonPkr': maxBudgetPerPersonPkr,
      };

  factory HikingPreferences.fromMap(Map<String, dynamic> map) {
    final expName = map['experience'] as String? ?? ExperienceLevel.intermediate.name;
    final fitName = map['fitness'] as String? ?? FitnessLevel.moderate.name;
    final diffName =
        map['preferredDifficulty'] as String? ?? HikeDifficulty.moderate.name;
    final rawInterests = map['interests'];
    final interests = rawInterests is List
        ? rawInterests
            .map((e) => ActivityCategory.values.firstWhere(
                  (c) => c.name == e.toString(),
                  orElse: () => ActivityCategory.hiking,
                ))
            .toSet()
        : <ActivityCategory>{ActivityCategory.hiking, ActivityCategory.sightseeing};
    return HikingPreferences(
      experience: ExperienceLevel.values.firstWhere(
        (e) => e.name == expName,
        orElse: () => ExperienceLevel.intermediate,
      ),
      fitness: FitnessLevel.values.firstWhere(
        (f) => f.name == fitName,
        orElse: () => FitnessLevel.moderate,
      ),
      interests: interests.isEmpty ? {ActivityCategory.hiking} : interests,
      availability: map['availability'] as String? ?? 'Weekends',
      preferredDifficulty: HikeDifficulty.values.firstWhere(
        (d) => d.name == diffName,
        orElse: () => HikeDifficulty.moderate,
      ),
      maxBudgetPerPersonPkr:
          (map['maxBudgetPerPersonPkr'] as num?)?.toInt() ?? 8000,
    );
  }
}

class HikerPeer {
  final String id;
  final String name;
  final String avatarInitials;
  final String city;
  final ExperienceLevel experience;
  final FitnessLevel fitness;
  final Set<ActivityCategory> interests;
  final String availability;
  final HikeDifficulty preferredDifficulty;
  final String bio;
  final int hikesCompleted;
  FriendStatus friendStatus;

  HikerPeer({
    required this.id,
    required this.name,
    required this.avatarInitials,
    required this.city,
    required this.experience,
    required this.fitness,
    required this.interests,
    required this.availability,
    required this.preferredDifficulty,
    required this.bio,
    required this.hikesCompleted,
    this.friendStatus = FriendStatus.none,
  });
}

class AiPeerMatch {
  final HikerPeer peer;
  final int scorePercent;
  final List<String> reasons;

  const AiPeerMatch({
    required this.peer,
    required this.scorePercent,
    required this.reasons,
  });
}

class AiFormedGroup {
  final String id;
  final String name;
  final String theme;
  final String suggestedHikeId;
  final List<HikerPeer> members;
  final int avgCompatibility;
  final VehicleType suggestedVehicle;
  final int estimatedPerPersonPkr;
  final String summary;
  bool isJoined;

  AiFormedGroup({
    required this.id,
    required this.name,
    required this.theme,
    required this.suggestedHikeId,
    required this.members,
    required this.avgCompatibility,
    required this.suggestedVehicle,
    required this.estimatedPerPersonPkr,
    required this.summary,
    this.isJoined = false,
  });
}

class ChatMessage {
  final String id;
  final String groupId;
  final String senderName;
  final String senderInitials;
  final String? senderId;
  final String text;
  final String? photoUrl;
  final DateTime createdAt;
  final bool isSystem;

  const ChatMessage({
    required this.id,
    required this.groupId,
    required this.senderName,
    required this.senderInitials,
    this.senderId,
    required this.text,
    this.photoUrl,
    required this.createdAt,
    this.isSystem = false,
  });

  String get timeLabel {
    final h = createdAt.hour % 12 == 0 ? 12 : createdAt.hour % 12;
    final m = createdAt.minute.toString().padLeft(2, '0');
    final suffix = createdAt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $suffix';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'groupId': groupId,
        'senderName': senderName,
        'senderInitials': senderInitials,
        'senderId': senderId,
        'text': text,
        'photoUrl': photoUrl,
        'createdAt': createdAt.toIso8601String(),
        'isSystem': isSystem,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map, {String? docId}) =>
      ChatMessage(
        id: (map['id'] as String?) ?? docId ?? '',
        groupId: map['groupId'] as String? ?? '',
        senderName: map['senderName'] as String? ?? 'Hiker',
        senderInitials: map['senderInitials'] as String? ?? 'HK',
        senderId: map['senderId'] as String?,
        text: map['text'] as String? ?? '',
        photoUrl: map['photoUrl'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        isSystem: map['isSystem'] as bool? ?? false,
      );
}

class TrailReview {
  final String id;
  final String hikeId;
  final String authorName;
  final String authorInitials;
  final int rating;
  final String comment;
  final String? photoUrl;
  final DateTime createdAt;

  const TrailReview({
    required this.id,
    required this.hikeId,
    required this.authorName,
    required this.authorInitials,
    required this.rating,
    required this.comment,
    this.photoUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'hikeId': hikeId,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'rating': rating,
        'comment': comment,
        'photoUrl': photoUrl,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TrailReview.fromMap(Map<String, dynamic> map, {String? docId}) =>
      TrailReview(
        id: (map['id'] as String?) ?? docId ?? '',
        hikeId: map['hikeId'] as String? ?? '',
        authorName: map['authorName'] as String? ?? 'Hiker',
        authorInitials: map['authorInitials'] as String? ?? 'HK',
        rating: ((map['rating'] as num?)?.toInt() ?? 5).clamp(1, 5),
        comment: map['comment'] as String? ?? '',
        photoUrl: map['photoUrl'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AiChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? suggestedHikeId;
  final String? suggestedCommunityId;
  final int? suggestedTabIndex;
  final String? suggestedTabLabel;
  final String? sourceLabel;
  final List<String> bulletItems;

  const AiChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.suggestedHikeId,
    this.suggestedCommunityId,
    this.suggestedTabIndex,
    this.suggestedTabLabel,
    this.sourceLabel,
    this.bulletItems = const [],
  });
}

class GearCategoryAdvice {
  final String title;
  final List<String> items;

  const GearCategoryAdvice({
    required this.title,
    required this.items,
  });
}
