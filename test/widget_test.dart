import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_new_appp/main.dart';
import 'package:my_new_appp/models/community.dart';
import 'package:my_new_appp/models/hike.dart';
import 'package:my_new_appp/models/pricing.dart';
import 'package:my_new_appp/services/ai_assistant_service.dart';
import 'package:my_new_appp/state/hike_state.dart';
import 'package:my_new_appp/theme/app_theme.dart';
import 'package:my_new_appp/widgets/featured_hike_card.dart';

final List<int> _kTransparentImage = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
];

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
}

class _MockHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
}

class _MockHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _MockHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => _kTransparentImage.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_kTransparentImage).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  group('HikeState Unit Tests', () {
    test('Initial sample hikes, galleries, and guest state are valid', () {
      final state = HikeState();
      expect(state.allHikes.length, greaterThanOrEqualTo(8));
      expect(state.isAuthenticated, isFalse);
      expect(state.userProfile, isNull);
      expect(state.joinedHikeIds, isEmpty);
      expect(state.savedHikeIds, isEmpty);
      expect(state.communities.length, greaterThanOrEqualTo(4));
      for (final h in state.allHikes) {
        expect(h.gallery.length, greaterThanOrEqualTo(2));
        expect(h.roadDistanceKm, greaterThan(0));
        expect(h.distanceKm, greaterThan(0));
        expect(h.activities, isNotEmpty);
      }
      for (final c in state.communities) {
        expect(c.isJoined, isFalse);
        for (final p in c.posts) {
          expect(p.isLikedByUser, isFalse);
        }
      }
    });

    test('Join and leave hike operations update slots and bookings reactively', () {
      final state = HikeState();
      final hike = state.allHikes.firstWhere((h) => h.id == 'hike-2');
      final initialSlots = hike.availableSlots;

      final joined = state.joinHike('hike-2');
      expect(joined, isTrue);
      expect(state.isJoined('hike-2'), isTrue);
      expect(state.getBooking('hike-2'), isNotNull);
      expect(hike.availableSlots, initialSlots - 1);

      final left = state.leaveHike('hike-2');
      expect(left, isTrue);
      expect(state.isJoined('hike-2'), isFalse);
      expect(state.getBooking('hike-2'), isNull);
      expect(hike.availableSlots, initialSlots);
    });

    test('Save and unsave toggle works properly', () {
      final state = HikeState();
      expect(state.isSaved('hike-3'), isFalse);
      state.toggleSaveHike('hike-3');
      expect(state.isSaved('hike-3'), isTrue);
      state.toggleSaveHike('hike-3');
      expect(state.isSaved('hike-3'), isFalse);
    });

    test('Search, difficulty, and activity filtering work properly', () {
      final state = HikeState();
      state.setSearchQuery('Mushkpuri');
      expect(state.filteredHikes.length, 1);
      expect(state.filteredHikes.first.title, contains('Mushkpuri'));

      state.setSearchQuery('');
      state.setSelectedDifficulty(HikeDifficulty.easy);
      for (final h in state.filteredHikes) {
        expect(h.difficulty, HikeDifficulty.easy);
      }

      state.resetFilters();
      state.setSelectedActivityFilter(ActivityCategory.camping);
      expect(state.filteredHikes, isNotEmpty);
      for (final h in state.filteredHikes) {
        expect(h.activityCategories.contains(ActivityCategory.camping), isTrue);
      }

      state.resetFilters();
      expect(state.filteredHikes.length, state.allHikes.length);
    });
  });

  group('Dynamic Pricing Engine Tests', () {
    test('Formula sums all components and separates road from trail distance', () {
      final state = HikeState();
      final hike = state.allHikes.firstWhere((h) => h.id == 'hike-8'); // Fairy Meadows
      final config = state.defaultBookingConfig(hike).copyWith(
            participants: 3,
            includeRoundTripTransport: true,
            includeEquipment: true,
            guidesCount: 2,
          );
      final breakdown = state.calculateBreakdown(hike, config);

      // Billable distance must be round-trip ROAD distance (490 * 2), never trail distance (15)
      expect(breakdown.roadDistanceBillableKm, hike.roadDistanceKm * 2);
      expect(breakdown.roadDistanceBillableKm, isNot(hike.distanceKm * 2));

      final expectedSubtotal = breakdown.transportationPkr +
          breakdown.accommodationPkr +
          breakdown.mealsPkr +
          breakdown.guidesPkr +
          breakdown.equipmentPkr +
          breakdown.activitiesPkr;
      expect(breakdown.subtotalPkr, expectedSubtotal);
      expect(breakdown.totalPkr, expectedSubtotal + breakdown.serviceFeePkr);
    });

    test('Guide is optional (0 by default) and transport rates are affordable', () {
      final state = HikeState();
      final hike = state.allHikes.firstWhere((h) => h.id == 'hike-2');
      final defaultConfig = state.defaultBookingConfig(hike);
      expect(defaultConfig.guidesCount, 0);

      final withoutGuide = state.calculateBreakdown(hike, defaultConfig);
      expect(withoutGuide.guidesPkr, 0);

      final withGuide = state.calculateBreakdown(
        hike,
        defaultConfig.copyWith(guidesCount: 1),
      );
      expect(withGuide.guidesPkr, greaterThan(0));
      expect(withGuide.totalPkr, greaterThan(withoutGuide.totalPkr));

      expect(state.pricingRates.rateForVehicle(VehicleType.sedan), lessThanOrEqualTo(25));
      expect(state.pricingRates.rateForVehicle(VehicleType.hiace), lessThanOrEqualTo(50));
      expect(state.pricingRates.rateForVehicle(VehicleType.coaster), lessThanOrEqualTo(70));
    });

    test('Admin pricing rate updates dynamically change trip estimates', () {
      final state = HikeState();
      final hike = state.allHikes.firstWhere((h) => h.id == 'hike-2');
      final before = state.dynamicPerPersonEstimate(hike);

      final updated = state.pricingRates.copyWith(
        serviceFeePercent: 18.0,
        mealRatePerPersonPkr: state.pricingRates.mealRatePerPersonPkr + 500,
      );
      state.updatePricingRates(updated);
      final after = state.dynamicPerPersonEstimate(hike);
      expect(after, greaterThan(before));

      state.resetPricingRates();
      expect(state.dynamicPerPersonEstimate(hike), before);
    });
  });

  group('Communities & Admin CRUD Tests', () {
    test('Users can create, join, post, like, and comment in communities', () {
      final state = HikeState();
      final initialCount = state.communities.length;

      state.createCommunity(
        name: 'Test Dawn Hikers',
        tagline: 'Morning climbs',
        description: 'Testing community lifecycle',
        category: CommunityCategory.beginnerHikers,
        location: 'Islamabad',
        coverImageUrl: state.allHikes.first.imageUrl,
      );
      expect(state.communities.length, initialCount + 1);

      final created = state.communities.first;
      state.addPostToCommunity(created.id, content: 'See you at 6 AM!');
      expect(created.posts.length, 1);

      final post = created.posts.first;
      state.toggleLikePost(created.id, post.id);
      expect(post.likesCount, 1);
      expect(post.isLikedByUser, isTrue);

      state.addCommentToPost(created.id, post.id, 'On my way!');
      expect(post.comments.length, 1);
    });

    test('Admin can add and remove gallery photos and activities', () {
      final state = HikeState();
      final hike = state.allHikes.first;
      final initialPhotos = hike.gallery.length;
      final initialActivities = hike.activities.length;

      state.addGalleryPhoto(
        hike.id,
        const GalleryPhoto(
          url: 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80',
          caption: 'Extra test view',
        ),
      );
      expect(state.findHikeById(hike.id)!.gallery.length, initialPhotos + 1);

      state.addActivityToHike(
        hike.id,
        const TripActivity(
          id: 'test-act',
          name: 'Night Bonfire Test',
          category: ActivityCategory.bonfire,
          description: 'Test bonfire',
          durationHours: 2.0,
          baseRatePerPersonPkr: 400,
        ),
      );
      expect(state.findHikeById(hike.id)!.activities.length, initialActivities + 1);

      state.removeActivityFromHike(hike.id, 'test-act');
      expect(state.findHikeById(hike.id)!.activities.length, initialActivities);
    });
  });

  group('HikeMate UI & Navigation Tests', () {
    testWidgets('Full flow: Home, Trip Details, Communities, My Hikes, Profile & Admin',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const HikeMateApp());
      await tester.pumpAndSettle();

      // Home Screen
      expect(find.textContaining('Ready for your next'), findsOneWidget);
      expect(find.text('Featured Destinations'), findsOneWidget);
      expect(find.text('Upcoming Hikes'), findsOneWidget);

      // Open Hike Details
      final trail3Card = find.text('Margalla Hills Trail 3 Summit');
      expect(trail3Card, findsWidgets);
      await tester.tap(trail3Card.first);
      await tester.pumpAndSettle();

      expect(find.text('Trail Overview'), findsOneWidget);
      expect(find.text('Trail Highlights'), findsOneWidget);
      expect(find.text('Available Participant Slots'), findsOneWidget);
      expect(find.text('Add Mountain Guide (Optional)'), findsOneWidget);
      expect(find.text('Transparent Price Breakdown'), findsOneWidget);
      expect(find.text('Hike Organizer'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Communities Tab
      await tester.tap(find.text('Communities'));
      await tester.pumpAndSettle();
      expect(find.text('Margalla First Steps'), findsOneWidget);

      // My Hikes Tab (empty for guest until booking)
      await tester.tap(find.text('My Hikes'));
      await tester.pumpAndSettle();
      expect(find.text('No Hikes Joined Yet'), findsOneWidget);

      // Saved Tab (empty for guest until saving)
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('No Saved Hikes'), findsOneWidget);

      // Profile Tab shows Guest Profile with no hardcoded user data
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Guest Profile'), findsOneWidget);
      expect(find.text('Hamza Arshad'), findsNothing);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Admin Dashboard'), findsOneWidget);

      await tester.tap(find.text('Admin Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Active Pricing Formula'), findsOneWidget);
    });

    testWidgets('Laptop layout renders NavigationRail and multi-column grids cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const HikeMateApp());
      await tester.pumpAndSettle();

      // Side NavigationRail replaces bottom NavigationBar on wide screens
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.backgroundColor, AppTheme.forestGreen);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('HikeMate'), findsOneWidget);

      // Save a hike from Home so we can verify the auto-dismissing Saved Undo SnackBar
      final bookmarkButtons = find.descendant(
        of: find.byType(FeaturedHikeCard),
        matching: find.byIcon(Icons.bookmark_outline_rounded),
      );
      expect(bookmarkButtons, findsWidgets);
      await tester.tap(bookmarkButtons.first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      final removeButtons = find.byTooltip('Remove from saved');
      expect(removeButtons, findsWidgets);
      await tester.tap(removeButtons.first);
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);

      // Communities renders 2-column grid cleanly
      await tester.tap(find.text('Communities'));
      await tester.pumpAndSettle();
      expect(find.text('Margalla First Steps'), findsOneWidget);

      // Profile & Admin Dashboard
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Admin Dashboard'), findsOneWidget);

      // Open Auth Screen and verify toggle
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back to HikeMate'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
    });
  });

  group('Firestore Serialization Tests', () {
    test('Hike, PricingRates, TripBooking, and HikingCommunity round-trip cleanly', () {
      final state = HikeState();
      final originalHike = state.allHikes.firstWhere((h) => h.id == 'hike-8');
      final decodedHike = Hike.fromMap(originalHike.toMap(), docId: originalHike.id);
      expect(decodedHike.title, originalHike.title);
      expect(decodedHike.roadDistanceKm, originalHike.roadDistanceKm);
      expect(decodedHike.distanceKm, originalHike.distanceKm);
      expect(decodedHike.gallery.length, originalHike.gallery.length);
      expect(decodedHike.activities.length, originalHike.activities.length);

      final rates = state.pricingRates;
      final decodedRates = PricingRates.fromMap(rates.toMap());
      expect(decodedRates.serviceFeePercent, rates.serviceFeePercent);
      expect(
        decodedRates.rateForVehicle(VehicleType.jeep4x4),
        rates.rateForVehicle(VehicleType.jeep4x4),
      );

      final community = state.communities.first;
      final post = community.posts.first;
      final decodedPost = CommunityPost.fromMap(post.toMap(), docId: post.id);
      expect(decodedPost.content, post.content);
      expect(decodedPost.comments.length, post.comments.length);

      final decodedCommunity = HikingCommunity.fromMap(
        community.toMap(),
        docId: community.id,
        posts: [decodedPost],
      );
      expect(decodedCommunity.name, community.name);
      expect(decodedCommunity.upcomingTrips.length, community.upcomingTrips.length);
    });
  });

  group('AI & Social Features Tests', () {
    test('AI Companion, Peer Matching, Group Formation & Equipment Advisor work properly', () {
      final state = HikeState();
      final beforeMsgs = state.aiChatMessages.length;
      state.sendAiChatMessage('Estimate price for Fairy Meadows for 4 hikers');
      expect(state.aiChatMessages.length, beforeMsgs + 2);
      expect(state.aiChatMessages.last.suggestedHikeId, 'hike-8');
      expect(
        state.aiChatMessages.last.bulletItems.any((b) => b.contains('Road distance')),
        isTrue,
      );

      state.sendAiChatMessage('i want some who is beggner');
      expect(state.aiChatMessages.last.suggestedTabIndex, 2);
      expect(state.aiChatMessages.last.text.toLowerCase(), contains('beginner'));
      expect(state.aiChatMessages.last.bulletItems, isNotEmpty);

      state.sendAiChatMessage('hiking buddies');
      expect(state.aiChatMessages.last.suggestedTabIndex, 2);
      expect(state.aiChatMessages.last.bulletItems, isNotEmpty);

      final matches = state.peerMatches;
      expect(matches, isNotEmpty);
      expect(matches.first.scorePercent, greaterThanOrEqualTo(matches.last.scorePercent));

      state.generateAiGroups();
      expect(state.formedGroups, isNotEmpty);
      final grp = state.formedGroups.first;
      expect(grp.estimatedPerPersonPkr, greaterThan(0));
      state.toggleJoinFormedGroup(grp.id);
      expect(grp.isJoined, isTrue);

      final fm = state.allHikes.firstWhere((h) => h.id == 'hike-8');
      final gear = AiAssistantService.adviseEquipment(
        hike: fm,
        selectedActivities: fm.activityCategories,
        includeOptionalGuide: false,
      );
      expect(gear.any((c) => c.title.contains('Camping')), isTrue);
    });

    test('Group chats, event RSVP, friend connections & trail reviews work properly', () {
      final state = HikeState();

      // Group Chat
      final initialChatCount = state.getGroupMessages('comm-1').length;
      state.sendGroupMessage('comm-1', 'Who wants to carpool?');
      expect(state.getGroupMessages('comm-1').length, initialChatCount + 1);

      // Event RSVP
      final comm = state.communities.first;
      final trip = comm.upcomingTrips.first;
      final initialSpots = trip.spotsRemaining;
      state.toggleJoinCommunityTrip(comm.id, trip.id);
      expect(trip.isUserJoined, isTrue);
      expect(trip.spotsRemaining, initialSpots - 1);
      state.toggleJoinCommunityTrip(comm.id, trip.id);
      expect(trip.isUserJoined, isFalse);
      expect(trip.spotsRemaining, initialSpots);

      // Friend connections
      final peer = state.peers.first;
      state.sendFriendRequest(peer.id);
      expect(state.connectedFriends.any((p) => p.id == peer.id), isTrue);
      state.removeFriend(peer.id);
      expect(state.connectedFriends.any((p) => p.id == peer.id), isFalse);

      // Trail reviews
      final revCount = state.getTrailReviews('hike-1').length;
      state.addTrailReview(hikeId: 'hike-1', rating: 5, comment: 'Crisp ridge view!');
      expect(state.getTrailReviews('hike-1').length, revCount + 1);
      expect(state.averageRatingForHike('hike-1'), isNotNull);
    });

    testWidgets('AI Hub and Community Chat open cleanly', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const HikeMateApp());
      await tester.pumpAndSettle();

      // Open HikeMate AI Hub via Home FAB
      await tester.tap(find.text('HikeMate AI'));
      await tester.pumpAndSettle();
      expect(find.text('Companion'), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Matches'), findsOneWidget);
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Gear'), findsOneWidget);

      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Form Compatible Groups'));
      await tester.pumpAndSettle();
      expect(find.text('Morning Trail Starters'), findsOneWidget);
    });
  });
}
