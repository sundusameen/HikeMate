import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/community.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../models/social.dart';
import '../services/ai_assistant_service.dart';
import '../services/firebase_service.dart';

class UserProfile {
  final String name;
  final String email;
  final String role;
  final String location;
  final String bio;
  final String avatarInitials;
  final String? photoUrl;
  final double totalKmHiked;
  final int totalElevationGain;

  const UserProfile({
    required this.name,
    this.email = '',
    this.role = '',
    this.location = '',
    this.bio = '',
    required this.avatarInitials,
    this.photoUrl,
    this.totalKmHiked = 0.0,
    this.totalElevationGain = 0,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? role,
    String? location,
    String? bio,
    String? avatarInitials,
    String? photoUrl,
    bool clearPhotoUrl = false,
    double? totalKmHiked,
    int? totalElevationGain,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      totalKmHiked: totalKmHiked ?? this.totalKmHiked,
      totalElevationGain: totalElevationGain ?? this.totalElevationGain,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role,
        'location': location,
        'bio': bio,
        'avatarInitials': avatarInitials,
        if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
        'totalKmHiked': totalKmHiked,
        'totalElevationGain': totalElevationGain,
      };

  static String initialsFromName(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class HikeState extends ChangeNotifier {
  final FirebaseService _firebase = FirebaseService.instance;

  final List<Hike> _hikes = SeedData.buildHikes();
  final List<HikingCommunity> _communities = SeedData.buildCommunities();
  final List<HikerPeer> _peers = SeedData.buildPeers();
  final Map<String, List<TrailReview>> _trailReviews = SeedData.buildTrailReviews();
  final Map<String, List<ChatMessage>> _groupChats = SeedData.buildInitialChats();
  final List<AiChatMessage> _aiChatMessages = [
    AiChatMessage(
      id: 'ai-welcome',
      text:
          'Hi! I am your HikeMate AI Companion. Ask me about trails, exact PKR prices (road vs trail km), packing gear, hiking buddies, or communities.',
      isUser: false,
      timestamp: DateTime.now(),
      bulletItems: const [
        'Estimate price for Fairy Meadows for 4 hikers',
        'Recommend a camping and bonfire trip',
        'What gear should I pack for Miranjani?',
        'Find compatible hiking buddies for me',
      ],
    ),
  ];
  List<AiFormedGroup> _formedGroups = [];
  HikingPreferences _hikingPreferences = const HikingPreferences();
  bool _isAiTyping = false;

  // Configurable Dynamic Pricing Rates (managed via Admin Dashboard)
  PricingRates _pricingRates = PricingRates.defaults();

  // User Joined, Saved & Detailed Bookings (populated from Firebase Auth/Firestore)
  final Set<String> _joinedHikeIds = {};
  final Set<String> _savedHikeIds = {};
  final Map<String, TripBooking> _bookings = {};

  // Filters
  String _searchQuery = '';
  HikeDifficulty? _selectedDifficulty;
  ActivityCategory? _selectedActivityFilter;
  CommunityCategory? _selectedCommunityCategory;
  String _communitySearchQuery = '';

  // Active authenticated user profile (null when no Firebase user is signed in)
  UserProfile? _userProfile;

  // Settings
  bool _offlineMapsEnabled = true;
  bool _trailNotificationsEnabled = true;
  String _distanceUnit = 'Kilometers (km)';

  // Cloud Sync & Auth Status
  bool _isFirebaseConnected = false;
  bool _isSyncingCloud = false;
  String? _lastSyncError;
  String? _currentUserId;
  bool _cloudInitialized = false;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<Hike>>? _tripsSub;
  StreamSubscription<PricingRates?>? _pricingSub;
  StreamSubscription<List<HikingCommunity>>? _communitiesSub;

  HikeState();

  // ---- Cloud Sync Initialization ----
  Future<void> initializeCloudSync() async {
    if (_cloudInitialized || !_firebase.isReady) return;
    _cloudInitialized = true;

    _authSub = _firebase.authStateChanges().listen((user) {
      unawaited(_handleAuthUserChanged(user));
    });

    await _startFirestoreListenersAndSeed();
  }

  Future<void> _startFirestoreListenersAndSeed({bool forceSeed = false}) async {
    if (!_firebase.isReady) return;
    _isSyncingCloud = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      await _firebase.seedInitialDataIfEmpty(
        defaultHikes: SeedData.buildHikes(),
        defaultCommunities: SeedData.buildCommunities(),
        defaultRates: PricingRates.defaults(),
        forceOverwrite: forceSeed,
      );

      _tripsSub?.cancel();
      _tripsSub = _firebase.watchTrips().listen(
        (remoteHikes) {
          if (remoteHikes.isNotEmpty) {
            _hikes
              ..clear()
              ..addAll(remoteHikes);
            _isFirebaseConnected = true;
            _lastSyncError = null;
            notifyListeners();
          }
        },
        onError: (Object err) {
          _lastSyncError = 'Firestore trips sync error (using local data)';
          _firebase.logNonFatal('watchTrips', err);
          notifyListeners();
        },
      );

      _pricingSub?.cancel();
      _pricingSub = _firebase.watchPricingRates().listen(
        (remoteRates) {
          if (remoteRates != null) {
            _pricingRates = remoteRates;
            _isFirebaseConnected = true;
            notifyListeners();
          }
        },
        onError: (Object err) {
          _firebase.logNonFatal('watchPricingRates', err);
        },
      );

      _communitiesSub?.cancel();
      _communitiesSub = _firebase
          .watchCommunities(currentUserId: _currentUserId)
          .listen(
        (remoteCommunities) {
          if (remoteCommunities.isNotEmpty) {
            _communities
              ..clear()
              ..addAll(remoteCommunities);
            _isFirebaseConnected = true;
            notifyListeners();
          }
        },
        onError: (Object err) {
          _firebase.logNonFatal('watchCommunities', err);
        },
      );

      _isFirebaseConnected = true;
    } catch (e) {
      _isFirebaseConnected = false;
      _lastSyncError = 'Offline or Firestore rules blocked sync — using local data.';
      _firebase.logNonFatal('initializeCloudSync', e);
    } finally {
      _isSyncingCloud = false;
      notifyListeners();
    }
  }

  Future<void> seedCloudSampleData() async {
    await _startFirestoreListenersAndSeed(forceSeed: true);
  }

  Future<void> _handleAuthUserChanged(User? user) async {
    if (user == null) {
      _currentUserId = null;
      _userProfile = null;
      _joinedHikeIds.clear();
      _savedHikeIds.clear();
      _bookings.clear();
      for (final c in _communities) {
        c.isJoined = false;
        for (final p in c.posts) {
          p.isLikedByUser = false;
        }
      }
      notifyListeners();
      return;
    }

    _currentUserId = user.uid;
    final displayName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'HikeMate Member');

    try {
      final data = await _firebase.fetchUserDoc(user.uid);
      if (data != null) {
        final name = (data['name'] as String?)?.trim().isNotEmpty == true
            ? data['name'] as String
            : displayName;
        _userProfile = UserProfile(
          name: name,
          email: user.email ?? (data['email'] as String? ?? ''),
          role: data['role'] as String? ?? 'HikeMate Member',
          location: data['location'] as String? ?? '',
          bio: data['bio'] as String? ?? '',
          avatarInitials:
              data['avatarInitials'] as String? ?? UserProfile.initialsFromName(name),
          totalKmHiked: (data['totalKmHiked'] as num?)?.toDouble() ?? 0.0,
          totalElevationGain: (data['totalElevationGain'] as num?)?.toInt() ?? 0,
        );
        final saved = data['savedHikeIds'];
        if (saved is List) {
          _savedHikeIds
            ..clear()
            ..addAll(saved.map((e) => e.toString()));
        }
        _offlineMapsEnabled = data['offlineMapsEnabled'] as bool? ?? true;
        _trailNotificationsEnabled =
            data['trailNotificationsEnabled'] as bool? ?? true;
        _distanceUnit = data['distanceUnit'] as String? ?? 'Kilometers (km)';
        final prefsRaw = data['hikingPreferences'];
        if (prefsRaw is Map) {
          _hikingPreferences = HikingPreferences.fromMap(
            Map<String, dynamic>.from(prefsRaw),
          );
        }
        final friendIdsRaw = data['friendIds'];
        if (friendIdsRaw is List) {
          final friendSet = friendIdsRaw.map((e) => e.toString()).toSet();
          for (final p in _peers) {
            p.friendStatus = friendSet.contains(p.id)
                ? FriendStatus.connected
                : FriendStatus.none;
          }
        }
      } else {
        _userProfile = UserProfile(
          name: displayName,
          email: user.email ?? '',
          role: 'HikeMate Member',
          location: '',
          bio: '',
          avatarInitials: UserProfile.initialsFromName(displayName),
          totalKmHiked: 0.0,
          totalElevationGain: 0,
        );
        await _persistUserProfile();
      }

      // Load user's saved bookings from Firestore
      final remoteBookings = await _firebase.fetchUserBookings(user.uid);
      _bookings.clear();
      _joinedHikeIds.clear();
      for (final b in remoteBookings) {
        _bookings[b.hikeId] = b;
        _joinedHikeIds.add(b.hikeId);
      }

      // Re-subscribe communities with active UID so join/like flags match
      _communitiesSub?.cancel();
      _communitiesSub = _firebase
          .watchCommunities(currentUserId: _currentUserId)
          .listen((remoteCommunities) {
        if (remoteCommunities.isNotEmpty) {
          _communities
            ..clear()
            ..addAll(remoteCommunities);
          notifyListeners();
        }
      });
    } catch (e) {
      _firebase.logNonFatal('handleAuthUserChanged', e);
    } finally {
      notifyListeners();
    }
  }

  Future<void> _persistUserProfile() async {
    final uid = _currentUserId;
    final profile = _userProfile;
    if (uid == null || profile == null || !_firebase.isReady) return;
    try {
      await _firebase.saveUserProfile(
        uid: uid,
        data: {
          ...profile.toMap(),
          'savedHikeIds': _savedHikeIds.toList(),
          'offlineMapsEnabled': _offlineMapsEnabled,
          'trailNotificationsEnabled': _trailNotificationsEnabled,
          'distanceUnit': _distanceUnit,
          'hikingPreferences': _hikingPreferences.toMap(),
          'friendIds': connectedFriends.map((p) => p.id).toList(),
        },
      );
    } catch (e) {
      _firebase.logNonFatal('saveUserProfile', e);
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _tripsSub?.cancel();
    _pricingSub?.cancel();
    _communitiesSub?.cancel();
    super.dispose();
  }

  // ---- Auth Actions ----
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_firebase.isReady) {
      throw const FirebaseSyncException(
        'Firebase is not initialized in this environment.',
      );
    }
    final cred = await _firebase.signInWithEmail(email: email, password: password);
    await _handleAuthUserChanged(cred.user);
  }

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    String location = '',
  }) async {
    if (!_firebase.isReady) {
      throw const FirebaseSyncException(
        'Firebase is not initialized in this environment.',
      );
    }
    final cred = await _firebase.signUpWithEmail(
      email: email,
      password: password,
      displayName: name,
    );
    _currentUserId = cred.user?.uid;
    _userProfile = UserProfile(
      name: name.trim(),
      email: email.trim(),
      role: 'HikeMate Member',
      location: location.trim(),
      bio: '',
      avatarInitials: UserProfile.initialsFromName(name),
      totalKmHiked: 0.0,
      totalElevationGain: 0,
    );
    _savedHikeIds.clear();
    _joinedHikeIds.clear();
    _bookings.clear();
    await _persistUserProfile();
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    if (!_firebase.isReady) {
      throw const FirebaseSyncException(
        'Firebase is not initialized in this environment.',
      );
    }
    await _firebase.sendPasswordReset(email);
  }

  Future<void> signOut() async {
    await _firebase.signOut();
    _currentUserId = null;
    _userProfile = null;
    _joinedHikeIds.clear();
    _savedHikeIds.clear();
    _bookings.clear();
    for (final c in _communities) {
      c.isJoined = false;
      for (final p in c.posts) {
        p.isLikedByUser = false;
      }
    }
    notifyListeners();
  }

  void updateUserProfile({
    required String name,
    required String location,
    required String bio,
  }) {
    final current = _userProfile;
    final trimmed = name.trim();
    if (current == null || trimmed.isEmpty) return;
    _userProfile = current.copyWith(
      name: trimmed,
      location: location.trim(),
      bio: bio.trim(),
      avatarInitials: UserProfile.initialsFromName(trimmed),
    );
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  // ---- Core Getters ----
  List<Hike> get allHikes => List.unmodifiable(_hikes);
  List<HikingCommunity> get communities => List.unmodifiable(_communities);
  PricingRates get pricingRates => _pricingRates;
  Set<String> get joinedHikeIds => Set.unmodifiable(_joinedHikeIds);
  Set<String> get savedHikeIds => Set.unmodifiable(_savedHikeIds);
  Map<String, TripBooking> get bookings => Map.unmodifiable(_bookings);
  String get searchQuery => _searchQuery;
  HikeDifficulty? get selectedDifficulty => _selectedDifficulty;
  ActivityCategory? get selectedActivityFilter => _selectedActivityFilter;
  CommunityCategory? get selectedCommunityCategory => _selectedCommunityCategory;
  String get communitySearchQuery => _communitySearchQuery;
  UserProfile? get userProfile => _userProfile;
  String get displayUserName => _userProfile?.name ?? 'Guest Hiker';
  String get displayUserInitials => _userProfile?.avatarInitials ?? 'G';
  bool get offlineMapsEnabled => _offlineMapsEnabled;
  bool get trailNotificationsEnabled => _trailNotificationsEnabled;
  String get distanceUnit => _distanceUnit;

  // Firebase status getters
  bool get isFirebaseReady => _firebase.isReady;
  bool get isFirebaseConnected => _isFirebaseConnected;
  bool get isSyncingCloud => _isSyncingCloud;
  String? get lastSyncError => _lastSyncError;
  bool get isAuthenticated => _currentUserId != null && _userProfile != null;
  String? get currentUserId => _currentUserId;
  String get currentUserEmail => _userProfile?.email ?? '';

  List<Hike> get featuredHikes => _hikes.where((h) => h.isFeatured).toList();

  List<Hike> get joinedHikes =>
      _hikes.where((h) => _joinedHikeIds.contains(h.id)).toList();

  List<Hike> get savedHikes =>
      _hikes.where((h) => _savedHikeIds.contains(h.id)).toList();

  List<HikingCommunity> get joinedCommunities =>
      _communities.where((c) => c.isJoined).toList();

  List<Hike> get filteredHikes {
    final q = _searchQuery.toLowerCase();
    return _hikes.where((hike) {
      final matchesQuery = q.isEmpty ||
          hike.title.toLowerCase().contains(q) ||
          hike.location.toLowerCase().contains(q) ||
          hike.region.toLowerCase().contains(q) ||
          hike.tagline.toLowerCase().contains(q);

      final matchesDifficulty = _selectedDifficulty == null ||
          hike.difficulty == _selectedDifficulty;

      final matchesActivity = _selectedActivityFilter == null ||
          hike.activityCategories.contains(_selectedActivityFilter);

      return matchesQuery && matchesDifficulty && matchesActivity;
    }).toList();
  }

  List<HikingCommunity> get filteredCommunities {
    final q = _communitySearchQuery.toLowerCase();
    return _communities.where((c) {
      final matchesCategory = _selectedCommunityCategory == null ||
          c.category == _selectedCommunityCategory;
      final matchesQuery = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.tagline.toLowerCase().contains(q) ||
          c.location.toLowerCase().contains(q) ||
          c.category.label.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  bool isJoined(String hikeId) => _joinedHikeIds.contains(hikeId);
  bool isSaved(String hikeId) => _savedHikeIds.contains(hikeId);
  TripBooking? getBooking(String hikeId) => _bookings[hikeId];

  Hike? findHikeById(String id) {
    final idx = _hikes.indexWhere((h) => h.id == id);
    return idx == -1 ? null : _hikes[idx];
  }

  // ---- Distance Formatting ----
  String formatDistance(double km) {
    if (_distanceUnit.startsWith('Miles')) {
      final mi = km * 0.621371;
      return '${mi.toStringAsFixed(mi >= 20 ? 0 : 1)} mi';
    }
    return km == km.roundToDouble() && km >= 20
        ? '${km.round()} km'
        : '${km.toStringAsFixed(1)} km';
  }

  // ---- Dynamic Pricing Helpers ----
  BookingConfiguration defaultBookingConfig(Hike hike) {
    final defaults = hike.activities
        .where((a) => a.isIncludedByDefault)
        .map((a) => a.id)
        .toSet();
    if (defaults.isEmpty && hike.activities.isNotEmpty) {
      defaults.add(hike.activities.first.id);
    }
    return BookingConfiguration(
      participants: 2,
      vehicleType: hike.recommendedVehicle,
      includeRoundTripTransport: true,
      includeEquipment: false,
      guidesCount: 0,
      selectedActivityIds: defaults,
    );
  }

  PriceBreakdown calculateBreakdown(Hike hike, BookingConfiguration config) {
    return PriceBreakdown.calculate(
      roadDistanceKm: hike.roadDistanceKm,
      durationDays: hike.durationDays,
      nights: hike.nights,
      mealsCount: hike.mealsCount,
      activities: hike.activities,
      config: config,
      rates: _pricingRates,
    );
  }

  int dynamicPerPersonEstimate(Hike hike) {
    final breakdown = calculateBreakdown(hike, defaultBookingConfig(hike));
    return breakdown.perPersonPkr;
  }

  String formattedDynamicPrice(Hike hike) =>
      PriceBreakdown.formatPkr(dynamicPerPersonEstimate(hike));

  void updatePricingRates(PricingRates newRates) {
    _pricingRates = newRates;
    notifyListeners();
    unawaited(_safeCloudCall('savePricingRates', () => _firebase.savePricingRates(newRates)));
  }

  void resetPricingRates() {
    updatePricingRates(PricingRates.defaults());
  }

  // ---- Filters ----
  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    notifyListeners();
  }

  void setSelectedDifficulty(HikeDifficulty? difficulty) {
    _selectedDifficulty = difficulty;
    notifyListeners();
  }

  void setSelectedActivityFilter(ActivityCategory? category) {
    _selectedActivityFilter = category;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedDifficulty = null;
    _selectedActivityFilter = null;
    notifyListeners();
  }

  void setSelectedCommunityCategory(CommunityCategory? category) {
    _selectedCommunityCategory = category;
    notifyListeners();
  }

  void setCommunitySearchQuery(String query) {
    _communitySearchQuery = query.trim();
    notifyListeners();
  }

  // ---- Booking / Join / Leave ----
  bool joinHike(String hikeId) {
    final hike = findHikeById(hikeId);
    if (hike == null) return false;
    final config = defaultBookingConfig(hike).copyWith(participants: 1);
    return bookHikeWithConfig(hikeId, config);
  }

  bool bookHikeWithConfig(String hikeId, BookingConfiguration config) {
    if (_joinedHikeIds.contains(hikeId)) return false;
    final hikeIndex = _hikes.indexWhere((h) => h.id == hikeId);
    if (hikeIndex == -1) return false;

    final hike = _hikes[hikeIndex];
    final pax = config.participants.clamp(1, hike.availableSlots);
    if (hike.availableSlots <= 0) return false;

    final safeConfig = config.copyWith(participants: pax);
    final breakdown = calculateBreakdown(hike, safeConfig);
    hike.bookedSlots += pax;
    final booking = TripBooking(
      hikeId: hikeId,
      bookedAt: DateTime.now(),
      configuration: safeConfig,
      breakdown: breakdown,
    );
    _joinedHikeIds.add(hikeId);
    _bookings[hikeId] = booking;
    notifyListeners();

    unawaited(
      _safeCloudCall(
        'updateHikeBookedSlots',
        () => _firebase.updateHikeBookedSlots(hikeId, hike.bookedSlots),
      ),
    );
    if (_currentUserId != null) {
      unawaited(
        _safeCloudCall(
          'saveBooking',
          () => _firebase.saveBooking(_currentUserId!, booking),
        ),
      );
    }
    return true;
  }

  bool leaveHike(String hikeId) {
    if (!_joinedHikeIds.contains(hikeId)) return false;
    final hikeIndex = _hikes.indexWhere((h) => h.id == hikeId);
    if (hikeIndex != -1) {
      final hike = _hikes[hikeIndex];
      final releasedSlots = _bookings[hikeId]?.configuration.participants ?? 1;
      hike.bookedSlots = (hike.bookedSlots - releasedSlots).clamp(0, hike.maxSlots);
      _joinedHikeIds.remove(hikeId);
      _bookings.remove(hikeId);
      notifyListeners();

      unawaited(
        _safeCloudCall(
          'updateHikeBookedSlots',
          () => _firebase.updateHikeBookedSlots(hikeId, hike.bookedSlots),
        ),
      );
      if (_currentUserId != null) {
        unawaited(
          _safeCloudCall(
            'deleteBooking',
            () => _firebase.deleteBooking(_currentUserId!, hikeId),
          ),
        );
      }
      return true;
    }
    return false;
  }

  void toggleSaveHike(String hikeId) {
    if (_savedHikeIds.contains(hikeId)) {
      _savedHikeIds.remove(hikeId);
    } else {
      _savedHikeIds.add(hikeId);
    }
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  // ---- Admin: Trips / Destinations / Galleries / Activities CRUD ----
  void addHike(Hike hike) {
    _hikes.insert(0, hike);
    notifyListeners();
    unawaited(_safeCloudCall('addHike', () => _firebase.saveHike(hike)));
  }

  void updateHike(Hike updated) {
    final idx = _hikes.indexWhere((h) => h.id == updated.id);
    if (idx != -1) {
      _hikes[idx] = updated;
      notifyListeners();
      unawaited(_safeCloudCall('updateHike', () => _firebase.saveHike(updated)));
    }
  }

  void deleteHike(String hikeId) {
    _hikes.removeWhere((h) => h.id == hikeId);
    _joinedHikeIds.remove(hikeId);
    _savedHikeIds.remove(hikeId);
    _bookings.remove(hikeId);
    notifyListeners();
    unawaited(_safeCloudCall('deleteHike', () => _firebase.deleteHike(hikeId)));
    if (_currentUserId != null) {
      unawaited(_persistUserProfile());
    }
  }

  void addGalleryPhoto(String hikeId, GalleryPhoto photo) {
    final idx = _hikes.indexWhere((h) => h.id == hikeId);
    if (idx == -1) return;
    final h = _hikes[idx];
    final updated = _cloneHike(h, gallery: [...h.gallery, photo]);
    _hikes[idx] = updated;
    notifyListeners();
    unawaited(_safeCloudCall('addGalleryPhoto', () => _firebase.saveHike(updated)));
  }

  void removeGalleryPhoto(String hikeId, int photoIndex) {
    final idx = _hikes.indexWhere((h) => h.id == hikeId);
    if (idx == -1) return;
    final h = _hikes[idx];
    if (h.gallery.length <= 1 || photoIndex < 0 || photoIndex >= h.gallery.length) {
      return;
    }
    final nextGallery = List<GalleryPhoto>.from(h.gallery)..removeAt(photoIndex);
    final updated = _cloneHike(
      h,
      gallery: nextGallery,
      imageUrl: nextGallery.first.url,
    );
    _hikes[idx] = updated;
    notifyListeners();
    unawaited(_safeCloudCall('removeGalleryPhoto', () => _firebase.saveHike(updated)));
  }

  void addActivityToHike(String hikeId, TripActivity activity) {
    final idx = _hikes.indexWhere((h) => h.id == hikeId);
    if (idx == -1) return;
    final h = _hikes[idx];
    final updated = _cloneHike(h, activities: [...h.activities, activity]);
    _hikes[idx] = updated;
    notifyListeners();
    unawaited(_safeCloudCall('addActivityToHike', () => _firebase.saveHike(updated)));
  }

  void updateActivityOnHike(String hikeId, TripActivity updatedActivity) {
    final idx = _hikes.indexWhere((h) => h.id == hikeId);
    if (idx == -1) return;
    final h = _hikes[idx];
    final next = h.activities
        .map((a) => a.id == updatedActivity.id ? updatedActivity : a)
        .toList();
    final updated = _cloneHike(h, activities: next);
    _hikes[idx] = updated;
    notifyListeners();
    unawaited(_safeCloudCall('updateActivityOnHike', () => _firebase.saveHike(updated)));
  }

  void removeActivityFromHike(String hikeId, String activityId) {
    final idx = _hikes.indexWhere((h) => h.id == hikeId);
    if (idx == -1) return;
    final h = _hikes[idx];
    final next = h.activities.where((a) => a.id != activityId).toList();
    final updated = _cloneHike(h, activities: next);
    _hikes[idx] = updated;
    notifyListeners();
    unawaited(_safeCloudCall('removeActivityFromHike', () => _firebase.saveHike(updated)));
  }

  Hike _cloneHike(
    Hike h, {
    String? imageUrl,
    List<GalleryPhoto>? gallery,
    List<TripActivity>? activities,
  }) {
    return Hike(
      id: h.id,
      title: h.title,
      tagline: h.tagline,
      location: h.location,
      region: h.region,
      difficulty: h.difficulty,
      distanceKm: h.distanceKm,
      roadDistanceKm: h.roadDistanceKm,
      elevationGainMeters: h.elevationGainMeters,
      altitudeMeters: h.altitudeMeters,
      durationText: h.durationText,
      durationDays: h.durationDays,
      nights: h.nights,
      mealsCount: h.mealsCount,
      bestSeason: h.bestSeason,
      travelInfo: h.travelInfo,
      recommendedVehicle: h.recommendedVehicle,
      date: h.date,
      meetupTime: h.meetupTime,
      meetupPoint: h.meetupPoint,
      pricePkr: h.pricePkr,
      imageUrl: imageUrl ?? h.imageUrl,
      gallery: gallery ?? h.gallery,
      description: h.description,
      highlights: h.highlights,
      whatsIncluded: h.whatsIncluded,
      equipmentList: h.equipmentList,
      activities: activities ?? h.activities,
      maxSlots: h.maxSlots,
      bookedSlots: h.bookedSlots,
      isFeatured: h.isFeatured,
      organizer: h.organizer,
    );
  }

  // ---- Communities & Admin Community CRUD ----
  void createCommunity({
    required String name,
    required String tagline,
    required String description,
    required CommunityCategory category,
    required String location,
    required String coverImageUrl,
  }) {
    final uid = _currentUserId;
    final community = HikingCommunity(
      id: 'comm-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      tagline: tagline,
      description: description,
      category: category,
      coverImageUrl: coverImageUrl,
      location: location,
      leadName: _userProfile?.name ?? 'Guest Hiker',
      leadInitials: _userProfile?.avatarInitials ?? 'G',
      memberCount: 1,
      memberIds: uid != null ? [uid] : const [],
      isJoined: true,
    );
    _communities.insert(0, community);
    notifyListeners();
    unawaited(_safeCloudCall('createCommunity', () => _firebase.saveCommunity(community)));
  }

  void updateCommunity(HikingCommunity updated) {
    final idx = _communities.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      _communities[idx] = updated;
      notifyListeners();
      unawaited(_safeCloudCall('updateCommunity', () => _firebase.saveCommunity(updated)));
    }
  }

  void deleteCommunity(String communityId) {
    _communities.removeWhere((c) => c.id == communityId);
    notifyListeners();
    unawaited(_safeCloudCall('deleteCommunity', () => _firebase.deleteCommunity(communityId)));
  }

  void toggleJoinCommunity(String communityId) {
    final idx = _communities.indexWhere((c) => c.id == communityId);
    if (idx == -1) return;
    final c = _communities[idx];
    c.isJoined = !c.isJoined;
    c.memberCount = (c.memberCount + (c.isJoined ? 1 : -1)).clamp(0, 999999);
    final uid = _currentUserId;
    if (uid != null) {
      if (c.isJoined) {
        if (!c.memberIds.contains(uid)) c.memberIds.add(uid);
      } else {
        c.memberIds.remove(uid);
      }
    }
    notifyListeners();
    unawaited(_safeCloudCall('toggleJoinCommunity', () => _firebase.saveCommunity(c)));
  }

  void addPostToCommunity(
    String communityId, {
    required String content,
    String? photoUrl,
  }) {
    final idx = _communities.indexWhere((c) => c.id == communityId);
    if (idx == -1) return;
    final post = CommunityPost(
      id: 'post-${DateTime.now().millisecondsSinceEpoch}',
      authorName: _userProfile?.name ?? 'Guest Hiker',
      authorRole: _userProfile?.role ?? 'Guest',
      authorInitials: _userProfile?.avatarInitials ?? 'G',
      content: content,
      photoUrl: (photoUrl != null && photoUrl.trim().isNotEmpty)
          ? photoUrl.trim()
          : null,
      timeAgo: 'Just now',
      likesCount: 0,
    );
    _communities[idx].posts.insert(0, post);
    notifyListeners();
    unawaited(
      _safeCloudCall(
        'addPostToCommunity',
        () => _firebase.saveCommunityPost(communityId, post),
      ),
    );
  }

  void toggleLikePost(String communityId, String postId) {
    final cIdx = _communities.indexWhere((c) => c.id == communityId);
    if (cIdx == -1) return;
    final pIdx = _communities[cIdx].posts.indexWhere((p) => p.id == postId);
    if (pIdx == -1) return;
    final post = _communities[cIdx].posts[pIdx];
    post.isLikedByUser = !post.isLikedByUser;
    post.likesCount =
        (post.likesCount + (post.isLikedByUser ? 1 : -1)).clamp(0, 999999);
    final uid = _currentUserId;
    if (uid != null) {
      if (post.isLikedByUser) {
        if (!post.likedBy.contains(uid)) post.likedBy.add(uid);
      } else {
        post.likedBy.remove(uid);
      }
    }
    notifyListeners();
    unawaited(
      _safeCloudCall(
        'toggleLikePost',
        () => _firebase.saveCommunityPost(communityId, post),
      ),
    );
  }

  void addCommentToPost(String communityId, String postId, String content) {
    final cIdx = _communities.indexWhere((c) => c.id == communityId);
    if (cIdx == -1) return;
    final pIdx = _communities[cIdx].posts.indexWhere((p) => p.id == postId);
    if (pIdx == -1) return;
    final post = _communities[cIdx].posts[pIdx];
    post.comments.add(
      CommunityComment(
        id: 'cmt-${DateTime.now().millisecondsSinceEpoch}',
        authorName: _userProfile?.name ?? 'Guest Hiker',
        authorInitials: _userProfile?.avatarInitials ?? 'G',
        content: content.trim(),
        timeAgo: 'Just now',
      ),
    );
    notifyListeners();
    unawaited(
      _safeCloudCall(
        'addCommentToPost',
        () => _firebase.saveCommunityPost(communityId, post),
      ),
    );
  }

  void addTripToCommunity(String communityId, CommunityTrip trip) {
    final cIdx = _communities.indexWhere((c) => c.id == communityId);
    if (cIdx == -1) return;
    final c = _communities[cIdx];
    c.upcomingTrips.insert(0, trip);
    notifyListeners();
    unawaited(_safeCloudCall('addTripToCommunity', () => _firebase.saveCommunity(c)));
  }

  void deleteTripFromCommunity(String communityId, String tripId) {
    final cIdx = _communities.indexWhere((c) => c.id == communityId);
    if (cIdx == -1) return;
    final c = _communities[cIdx];
    c.upcomingTrips.removeWhere((t) => t.id == tripId);
    notifyListeners();
    unawaited(
      _safeCloudCall('deleteTripFromCommunity', () => _firebase.saveCommunity(c)),
    );
  }

  void toggleJoinCommunityTrip(String communityId, String tripId) {
    final cIdx = _communities.indexWhere((c) => c.id == communityId);
    if (cIdx == -1) return;
    final c = _communities[cIdx];
    final tIdx = c.upcomingTrips.indexWhere((t) => t.id == tripId);
    if (tIdx == -1) return;
    final trip = c.upcomingTrips[tIdx];
    final name = displayUserName;
    if (trip.isUserJoined) {
      trip.isUserJoined = false;
      trip.attendeeNames.remove(name);
      trip.spotsRemaining += 1;
    } else {
      if (trip.spotsRemaining <= 0) return;
      trip.isUserJoined = true;
      if (!trip.attendeeNames.contains(name)) {
        trip.attendeeNames.add(name);
      }
      trip.spotsRemaining -= 1;
    }
    notifyListeners();
    unawaited(
      _safeCloudCall('toggleJoinCommunityTrip', () => _firebase.saveCommunity(c)),
    );
  }

  // ---- AI Features: Companion, Preferences, Matching, Groups, Planner, Gear ----
  HikingPreferences get hikingPreferences => _hikingPreferences;
  List<HikerPeer> get peers => List.unmodifiable(_peers);
  List<AiChatMessage> get aiChatMessages => List.unmodifiable(_aiChatMessages);
  List<AiFormedGroup> get formedGroups => List.unmodifiable(_formedGroups);
  bool get isAiTyping => _isAiTyping;

  List<AiPeerMatch> get peerMatches => AiAssistantService.matchPeers(
        preferences: _hikingPreferences,
        peers: _peers,
      );

  List<HikerPeer> get connectedFriends =>
      _peers.where((p) => p.friendStatus == FriendStatus.connected).toList();

  List<HikerPeer> get pendingFriends => _peers
      .where((p) =>
          p.friendStatus == FriendStatus.outgoingPending ||
          p.friendStatus == FriendStatus.incomingPending)
      .toList();

  void updateHikingPreferences(HikingPreferences updated) {
    _hikingPreferences = updated;
    if (_formedGroups.isNotEmpty) {
      _formedGroups = AiAssistantService.formCompatibleGroups(
        preferences: _hikingPreferences,
        peers: _peers,
        hikes: _hikes,
        rates: _pricingRates,
      );
    }
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  Future<void> sendAiChatMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isAiTyping) return;
    final priorHistory = List<AiChatMessage>.from(_aiChatMessages);
    _aiChatMessages.add(
      AiChatMessage(
        id: 'u-${DateTime.now().millisecondsSinceEpoch}',
        text: trimmed,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );

    if (!_firebase.isReady) {
      final reply = AiAssistantService.respond(
        prompt: trimmed,
        hikes: _hikes,
        communities: _communities,
        rates: _pricingRates,
        preferences: _hikingPreferences,
        peers: _peers,
      );
      _aiChatMessages.add(reply);
      notifyListeners();
      return;
    }

    _isAiTyping = true;
    notifyListeners();
    try {
      final reply = await AiAssistantService.respondWithFirebaseAi(
        prompt: trimmed,
        hikes: _hikes,
        communities: _communities,
        rates: _pricingRates,
        preferences: _hikingPreferences,
        peers: _peers,
        history: priorHistory,
      );
      _aiChatMessages.add(reply);
    } finally {
      _isAiTyping = false;
      notifyListeners();
    }
  }

  void generateAiGroups() {
    _formedGroups = AiAssistantService.formCompatibleGroups(
      preferences: _hikingPreferences,
      peers: _peers,
      hikes: _hikes,
      rates: _pricingRates,
    );
    notifyListeners();
  }

  void toggleJoinFormedGroup(String groupId) {
    final idx = _formedGroups.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final grp = _formedGroups[idx];
    grp.isJoined = !grp.isJoined;
    if (grp.isJoined && !_groupChats.containsKey(grp.id)) {
      _groupChats[grp.id] = [
        ChatMessage(
          id: 'sys-${DateTime.now().millisecondsSinceEpoch}',
          groupId: grp.id,
          senderName: 'HikeMate AI',
          senderInitials: 'AI',
          text:
              'Group "${grp.name}" created! Coordinate transport split (${grp.suggestedVehicle.shortLabel}) and meetup details here.',
          createdAt: DateTime.now(),
          isSystem: true,
        ),
      ];
    }
    notifyListeners();
  }

  // ---- Friend Connections ----
  void sendFriendRequest(String peerId) {
    final idx = _peers.indexWhere((p) => p.id == peerId);
    if (idx == -1) return;
    _peers[idx].friendStatus = FriendStatus.connected; // Instant demo connect + persisted locally
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  void removeFriend(String peerId) {
    final idx = _peers.indexWhere((p) => p.id == peerId);
    if (idx == -1) return;
    _peers[idx].friendStatus = FriendStatus.none;
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  // ---- Group Chats (Community & AI Formed Groups) ----
  List<ChatMessage> getGroupMessages(String groupId) =>
      List.unmodifiable(_groupChats[groupId] ?? const []);

  void sendGroupMessage(String groupId, String text, {String? photoUrl}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty && (photoUrl == null || photoUrl.trim().isEmpty)) return;
    final msg = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      groupId: groupId,
      senderName: displayUserName,
      senderInitials: displayUserInitials,
      senderId: _currentUserId,
      text: trimmed.isEmpty ? 'Shared a trail photo' : trimmed,
      photoUrl: (photoUrl != null && photoUrl.trim().isNotEmpty)
          ? photoUrl.trim()
          : null,
      createdAt: DateTime.now(),
    );
    _groupChats.putIfAbsent(groupId, () => []).add(msg);
    notifyListeners();
    unawaited(
      _safeCloudCall('sendGroupMessage', () => _firebase.sendGroupMessage(msg)),
    );
  }

  // ---- Trail Reviews & Photos ----
  List<TrailReview> getTrailReviews(String hikeId) =>
      List.unmodifiable(_trailReviews[hikeId] ?? const []);

  double? averageRatingForHike(String hikeId) {
    final list = _trailReviews[hikeId];
    if (list == null || list.isEmpty) return null;
    final total = list.fold<int>(0, (sum, r) => sum + r.rating);
    return total / list.length;
  }

  void addTrailReview({
    required String hikeId,
    required int rating,
    required String comment,
    String? photoUrl,
  }) {
    final review = TrailReview(
      id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
      hikeId: hikeId,
      authorName: displayUserName,
      authorInitials: displayUserInitials,
      rating: rating.clamp(1, 5),
      comment: comment.trim(),
      photoUrl: (photoUrl != null && photoUrl.trim().isNotEmpty)
          ? photoUrl.trim()
          : null,
      createdAt: DateTime.now(),
    );
    _trailReviews.putIfAbsent(hikeId, () => []).insert(0, review);
    notifyListeners();
    unawaited(
      _safeCloudCall('saveTrailReview', () => _firebase.saveTrailReview(review)),
    );
  }

  // ---- Settings ----
  void toggleOfflineMaps(bool value) {
    _offlineMapsEnabled = value;
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  void toggleTrailNotifications(bool value) {
    _trailNotificationsEnabled = value;
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  void setDistanceUnit(String unit) {
    _distanceUnit = unit;
    notifyListeners();
    unawaited(_persistUserProfile());
  }

  Future<void> _safeCloudCall(
    String opName,
    Future<void> Function() action,
  ) async {
    if (!_firebase.isReady) return;
    try {
      await action();
    } catch (e) {
      _firebase.logNonFatal(opName, e);
    }
  }
}

class HikeScope extends InheritedNotifier<HikeState> {
  const HikeScope({
    super.key,
    required HikeState state,
    required super.child,
  }) : super(notifier: state);

  static HikeState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HikeScope>();
    assert(
      scope != null && scope.notifier != null,
      'No HikeScope found in context',
    );
    return scope!.notifier!;
  }
}
