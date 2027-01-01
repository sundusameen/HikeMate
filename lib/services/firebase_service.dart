import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/community.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../models/social.dart';

class FirebaseSyncException implements Exception {
  final String message;
  const FirebaseSyncException(this.message);
  @override
  String toString() => message;
}

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool get isReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tripsCol =>
      _db.collection('trips');
  DocumentReference<Map<String, dynamic>> get _pricingDoc =>
      _db.collection('settings').doc('pricing_rates');
  CollectionReference<Map<String, dynamic>> get _communitiesCol =>
      _db.collection('communities');
  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _db.collection('users');

  User? get currentUser => isReady ? _auth.currentUser : null;

  Stream<User?> authStateChanges() {
    if (!isReady) return const Stream<User?>.empty();
    return _auth.authStateChanges();
  }

  // ---- Authentication ----
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(displayName.trim());
    return cred;
  }

  Future<void> updateDisplayName(String displayName) async {
    final user = currentUser;
    if (user == null) return;
    await user.updateDisplayName(displayName.trim());
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    if (!isReady) return;
    await _auth.signOut();
  }

  // ---- Seeding ----
  Future<void> seedInitialDataIfEmpty({
    required List<Hike> defaultHikes,
    required List<HikingCommunity> defaultCommunities,
    required PricingRates defaultRates,
    bool forceOverwrite = false,
  }) async {
    if (!isReady) return;

    final tripsSnap = await _tripsCol.limit(1).get();
    if (forceOverwrite || tripsSnap.docs.isEmpty) {
      final batch = _db.batch();
      for (final hike in defaultHikes) {
        batch.set(_tripsCol.doc(hike.id), hike.toMap());
      }
      await batch.commit();
    }

    final pricingSnap = await _pricingDoc.get();
    if (forceOverwrite || !pricingSnap.exists) {
      await _pricingDoc.set(defaultRates.toMap());
    }

    final commSnap = await _communitiesCol.limit(1).get();
    if (forceOverwrite || commSnap.docs.isEmpty) {
      for (final community in defaultCommunities) {
        await _communitiesCol.doc(community.id).set(community.toMap());
        if (community.posts.isNotEmpty) {
          final postsBatch = _db.batch();
          final postsCol = _communitiesCol.doc(community.id).collection('posts');
          for (final post in community.posts) {
            postsBatch.set(postsCol.doc(post.id), post.toMap());
          }
          await postsBatch.commit();
        }
      }
    }
  }

  // ---- Real-time Streams ----
  Stream<List<Hike>> watchTrips() {
    if (!isReady) return const Stream<List<Hike>>.empty();
    return _tripsCol.snapshots().map(
          (snap) => snap.docs
              .map((doc) => Hike.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  Stream<PricingRates?> watchPricingRates() {
    if (!isReady) return const Stream<PricingRates?>.empty();
    return _pricingDoc.snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return PricingRates.fromMap(data);
    });
  }

  Stream<List<HikingCommunity>> watchCommunities({String? currentUserId}) {
    if (!isReady) return const Stream<List<HikingCommunity>>.empty();
    return _communitiesCol.snapshots().asyncMap((snap) async {
      final list = <HikingCommunity>[];
      for (final doc in snap.docs) {
        final postsSnap = await _communitiesCol
            .doc(doc.id)
            .collection('posts')
            .get();
        final posts = postsSnap.docs
            .map((p) => CommunityPost.fromMap(
                  p.data(),
                  docId: p.id,
                  currentUserId: currentUserId,
                ))
            .toList();
        list.add(
          HikingCommunity.fromMap(
            doc.data(),
            docId: doc.id,
            currentUserId: currentUserId,
            posts: posts,
          ),
        );
      }
      return list;
    });
  }

  Stream<List<CommunityPost>> watchCommunityPosts(
    String communityId, {
    String? currentUserId,
  }) {
    if (!isReady) return const Stream<List<CommunityPost>>.empty();
    return _communitiesCol
        .doc(communityId)
        .collection('posts')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((p) => CommunityPost.fromMap(
                    p.data(),
                    docId: p.id,
                    currentUserId: currentUserId,
                  ))
              .toList(),
        );
  }

  // ---- Trips / Galleries / Activities Writes ----
  Future<void> saveHike(Hike hike) async {
    if (!isReady) return;
    await _tripsCol.doc(hike.id).set(hike.toMap());
  }

  Future<void> deleteHike(String hikeId) async {
    if (!isReady) return;
    await _tripsCol.doc(hikeId).delete();
  }

  Future<void> updateHikeBookedSlots(String hikeId, int bookedSlots) async {
    if (!isReady) return;
    await _tripsCol.doc(hikeId).update({'bookedSlots': bookedSlots});
  }

  // ---- Pricing Rates Writes ----
  Future<void> savePricingRates(PricingRates rates) async {
    if (!isReady) return;
    await _pricingDoc.set(rates.toMap());
  }

  // ---- Communities / Posts / Likes / Comments Writes ----
  Future<void> saveCommunity(HikingCommunity community) async {
    if (!isReady) return;
    await _communitiesCol.doc(community.id).set(community.toMap());
  }

  Future<void> deleteCommunity(String communityId) async {
    if (!isReady) return;
    await _communitiesCol.doc(communityId).delete();
  }

  Future<void> saveCommunityPost(String communityId, CommunityPost post) async {
    if (!isReady) return;
    await _communitiesCol
        .doc(communityId)
        .collection('posts')
        .doc(post.id)
        .set(post.toMap());
  }

  // ---- Per-User Profile & Bookings ----
  Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    if (!isReady) return null;
    final snap = await _usersCol.doc(uid).get();
    return snap.data();
  }

  Future<void> saveUserProfile({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    if (!isReady) return;
    await _usersCol.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<List<TripBooking>> fetchUserBookings(String uid) async {
    if (!isReady) return const [];
    final snap = await _usersCol.doc(uid).collection('bookings').get();
    return snap.docs
        .map((doc) => TripBooking.fromMap(doc.data()))
        .toList();
  }

  Future<void> saveBooking(String uid, TripBooking booking) async {
    if (!isReady) return;
    await _usersCol
        .doc(uid)
        .collection('bookings')
        .doc(booking.hikeId)
        .set(booking.toMap());
  }

  Future<void> deleteBooking(String uid, String hikeId) async {
    if (!isReady) return;
    await _usersCol.doc(uid).collection('bookings').doc(hikeId).delete();
  }

  // ---- Group Chats ----
  Stream<List<ChatMessage>> watchGroupMessages(String groupId) {
    if (!isReady) return const Stream<List<ChatMessage>>.empty();
    return _db
        .collection('group_chats')
        .doc(groupId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatMessage.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  Future<void> sendGroupMessage(ChatMessage message) async {
    if (!isReady) return;
    await _db
        .collection('group_chats')
        .doc(message.groupId)
        .collection('messages')
        .doc(message.id)
        .set(message.toMap());
  }

  // ---- Trail Reviews & Photos ----
  Stream<List<TrailReview>> watchTrailReviews(String hikeId) {
    if (!isReady) return const Stream<List<TrailReview>>.empty();
    return _tripsCol
        .doc(hikeId)
        .collection('reviews')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => TrailReview.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  Future<void> saveTrailReview(TrailReview review) async {
    if (!isReady) return;
    await _tripsCol
        .doc(review.hikeId)
        .collection('reviews')
        .doc(review.id)
        .set(review.toMap());
  }

  void logNonFatal(String context, Object error) {
    if (kDebugMode) {
      debugPrint('[FirebaseService] $context: $error');
    }
  }
}
