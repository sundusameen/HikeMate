import 'package:flutter/material.dart';
import 'hike.dart';

enum CommunityCategory {
  beginnerHikers,
  camping,
  photography,
  femaleHiking,
  alpineTrekking;

  String get label {
    switch (this) {
      case CommunityCategory.beginnerHikers:
        return 'Beginner Hikers';
      case CommunityCategory.camping:
        return 'Camping';
      case CommunityCategory.photography:
        return 'Photography';
      case CommunityCategory.femaleHiking:
        return 'Female Hiking Groups';
      case CommunityCategory.alpineTrekking:
        return 'Alpine Trekking';
    }
  }

  String get shortLabel {
    switch (this) {
      case CommunityCategory.beginnerHikers:
        return 'Beginners';
      case CommunityCategory.camping:
        return 'Camping';
      case CommunityCategory.photography:
        return 'Photography';
      case CommunityCategory.femaleHiking:
        return 'Women Only';
      case CommunityCategory.alpineTrekking:
        return 'Alpine';
    }
  }

  IconData get icon {
    switch (this) {
      case CommunityCategory.beginnerHikers:
        return Icons.directions_walk_rounded;
      case CommunityCategory.camping:
        return Icons.cabin_rounded;
      case CommunityCategory.photography:
        return Icons.photo_camera_outlined;
      case CommunityCategory.femaleHiking:
        return Icons.groups_rounded;
      case CommunityCategory.alpineTrekking:
        return Icons.terrain_rounded;
    }
  }
}

class CommunityComment {
  final String id;
  final String authorName;
  final String authorInitials;
  final String content;
  final String timeAgo;

  const CommunityComment({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.content,
    required this.timeAgo,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'content': content,
        'timeAgo': timeAgo,
      };

  factory CommunityComment.fromMap(Map<String, dynamic> map) => CommunityComment(
        id: map['id'] as String? ?? '',
        authorName: map['authorName'] as String? ?? 'Hiker',
        authorInitials: map['authorInitials'] as String? ?? 'HK',
        content: map['content'] as String? ?? '',
        timeAgo: map['timeAgo'] as String? ?? 'Just now',
      );
}

class CommunityPost {
  final String id;
  final String authorName;
  final String authorRole;
  final String authorInitials;
  final String content;
  final String? photoUrl;
  final String timeAgo;
  int likesCount;
  bool isLikedByUser;
  final List<String> likedBy;
  final List<CommunityComment> comments;

  CommunityPost({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.authorInitials,
    required this.content,
    this.photoUrl,
    required this.timeAgo,
    required this.likesCount,
    this.isLikedByUser = false,
    List<String>? likedBy,
    List<CommunityComment>? comments,
  })  : likedBy = likedBy ?? [],
        comments = comments ?? [];

  Map<String, dynamic> toMap() => {
        'id': id,
        'authorName': authorName,
        'authorRole': authorRole,
        'authorInitials': authorInitials,
        'content': content,
        'photoUrl': photoUrl,
        'timeAgo': timeAgo,
        'likesCount': likesCount,
        'likedBy': likedBy,
        'comments': comments.map((c) => c.toMap()).toList(),
      };

  factory CommunityPost.fromMap(
    Map<String, dynamic> map, {
    String? docId,
    String? currentUserId,
  }) {
    final likedList = (map['likedBy'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    final rawComments = map['comments'];
    final comments = rawComments is List
        ? rawComments
            .map((e) =>
                CommunityComment.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <CommunityComment>[];
    return CommunityPost(
      id: (map['id'] as String?) ?? docId ?? '',
      authorName: map['authorName'] as String? ?? 'Hiker',
      authorRole: map['authorRole'] as String? ?? 'Member',
      authorInitials: map['authorInitials'] as String? ?? 'HK',
      content: map['content'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
      timeAgo: map['timeAgo'] as String? ?? 'Recently',
      likesCount: (map['likesCount'] as num?)?.toInt() ?? likedList.length,
      likedBy: likedList,
      isLikedByUser:
          currentUserId != null && likedList.contains(currentUserId),
      comments: comments,
    );
  }
}

class CommunityTrip {
  final String id;
  final String title;
  final String dateLabel;
  final String meetupPoint;
  final HikeDifficulty difficulty;
  int spotsRemaining;
  final String hostName;
  final String? linkedHikeId;
  final List<String> attendeeNames;
  bool isUserJoined;

  CommunityTrip({
    required this.id,
    required this.title,
    required this.dateLabel,
    required this.meetupPoint,
    required this.difficulty,
    required this.spotsRemaining,
    required this.hostName,
    this.linkedHikeId,
    List<String>? attendeeNames,
    this.isUserJoined = false,
  }) : attendeeNames = attendeeNames ?? [];

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'dateLabel': dateLabel,
        'meetupPoint': meetupPoint,
        'difficulty': difficulty.name,
        'spotsRemaining': spotsRemaining,
        'hostName': hostName,
        'linkedHikeId': linkedHikeId,
        'attendeeNames': attendeeNames,
      };

  factory CommunityTrip.fromMap(Map<String, dynamic> map) {
    final diffName = map['difficulty'] as String? ?? HikeDifficulty.moderate.name;
    final difficulty = HikeDifficulty.values.firstWhere(
      (d) => d.name == diffName,
      orElse: () => HikeDifficulty.moderate,
    );
    final rawAttendees = map['attendeeNames'];
    return CommunityTrip(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Group Hike',
      dateLabel: map['dateLabel'] as String? ?? '',
      meetupPoint: map['meetupPoint'] as String? ?? '',
      difficulty: difficulty,
      spotsRemaining: (map['spotsRemaining'] as num?)?.toInt() ?? 10,
      hostName: map['hostName'] as String? ?? 'Host',
      linkedHikeId: map['linkedHikeId'] as String?,
      attendeeNames: rawAttendees is List
          ? rawAttendees.map((e) => e.toString()).toList()
          : <String>[],
    );
  }
}

class HikingCommunity {
  final String id;
  final String name;
  final String tagline;
  final String description;
  final CommunityCategory category;
  final String coverImageUrl;
  final String location;
  final String leadName;
  final String leadInitials;
  int memberCount;
  bool isJoined;
  final List<String> memberIds;
  final List<CommunityPost> posts;
  final List<CommunityTrip> upcomingTrips;

  HikingCommunity({
    required this.id,
    required this.name,
    required this.tagline,
    required this.description,
    required this.category,
    required this.coverImageUrl,
    required this.location,
    required this.leadName,
    required this.leadInitials,
    required this.memberCount,
    this.isJoined = false,
    List<String>? memberIds,
    List<CommunityPost>? posts,
    List<CommunityTrip>? upcomingTrips,
  })  : memberIds = memberIds ?? [],
        posts = posts ?? [],
        upcomingTrips = upcomingTrips ?? [];

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'tagline': tagline,
        'description': description,
        'category': category.name,
        'coverImageUrl': coverImageUrl,
        'location': location,
        'leadName': leadName,
        'leadInitials': leadInitials,
        'memberCount': memberCount,
        'memberIds': memberIds,
        'upcomingTrips': upcomingTrips.map((t) => t.toMap()).toList(),
      };

  factory HikingCommunity.fromMap(
    Map<String, dynamic> map, {
    String? docId,
    String? currentUserId,
    List<CommunityPost>? posts,
  }) {
    final catName = map['category'] as String? ?? CommunityCategory.beginnerHikers.name;
    final category = CommunityCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => CommunityCategory.beginnerHikers,
    );
    final members = (map['memberIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    final rawTrips = map['upcomingTrips'];
    final trips = rawTrips is List
        ? rawTrips
            .map((e) =>
                CommunityTrip.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <CommunityTrip>[];
    return HikingCommunity(
      id: (map['id'] as String?) ?? docId ?? '',
      name: map['name'] as String? ?? 'Hiking Group',
      tagline: map['tagline'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: category,
      coverImageUrl: map['coverImageUrl'] as String? ?? '',
      location: map['location'] as String? ?? 'Pakistan',
      leadName: map['leadName'] as String? ?? 'Organizer',
      leadInitials: map['leadInitials'] as String? ?? 'OR',
      memberCount: (map['memberCount'] as num?)?.toInt() ?? members.length,
      memberIds: members,
      isJoined: currentUserId != null && members.contains(currentUserId),
      posts: posts,
      upcomingTrips: trips,
    );
  }
}
