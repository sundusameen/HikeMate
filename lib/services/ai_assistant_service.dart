import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/community.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../models/social.dart';

class PlannedTripSuggestion {
  final Hike hike;
  final BookingConfiguration config;
  final PriceBreakdown breakdown;
  final List<String> reasons;

  const PlannedTripSuggestion({
    required this.hike,
    required this.config,
    required this.breakdown,
    required this.reasons,
  });
}

/// Hybrid AI engine for HikeMate.
/// Uses Firebase AI Logic (Gemini) when Firebase is initialized & AI Logic is
/// enabled, with automatic grounded fallback to the local deterministic engine
/// so pricing, trails, peer matching, and gear advice never break offline.
class AiAssistantService {
  const AiAssistantService._();

  static const String defaultGeminiModel = 'gemini-3.5-flash-lite';

  /// Last error message from Firebase AI Logic (shown in UI banner for easy troubleshooting).
  static String? lastAiError;

  static Future<AiChatMessage> respondWithFirebaseAi({
    required String prompt,
    required List<Hike> hikes,
    required List<HikingCommunity> communities,
    required PricingRates rates,
    required HikingPreferences preferences,
    required List<HikerPeer> peers,
    List<AiChatMessage> history = const [],
  }) async {
    if (Firebase.apps.isEmpty) {
      lastAiError = 'Firebase is not initialized. Stop & restart the app.';
      return respond(
        prompt: prompt,
        hikes: hikes,
        communities: communities,
        rates: rates,
        preferences: preferences,
        peers: peers,
        sourceLabel: 'Local Fallback',
      );
    }

    try {
      final contextSnapshot = _buildContextSnapshot(
        hikes: hikes,
        communities: communities,
        rates: rates,
        preferences: preferences,
        peers: peers,
      );

      final model = FirebaseAI.googleAI().generativeModel(
        model: defaultGeminiModel,
        generationConfig: GenerationConfig(
          temperature: 0.4,
          responseMimeType: 'application/json',
        ),
        systemInstruction: Content.system(
          '''
You are HikeMate AI, a friendly, concise hiking assistant for Pakistan trails.
Handle typos, casual phrasing, and follow-up questions naturally.
Use ONLY the live app data provided below. NEVER invent prices, trail IDs, or community IDs.
Keep hiking trail distance strictly separate from road distance (transportation uses road distance only).
Mountain guides are OPTIONAL and off by default unless the user explicitly asks for one.

Return ONLY valid JSON with this exact shape:
{
  "reply": "Short helpful response (1-3 sentences)",
  "bullets": ["Up to 5 concise bullet strings"],
  "suggestedHikeId": "exact hike id from data or null",
  "suggestedCommunityId": "exact community id from data or null",
  "suggestedTabIndex": null or 1 (Planner) or 2 (Peer Matches) or 3 (AI Groups) or 4 (Gear Advisor),
  "suggestedTabLabel": "Short button label like Open Peer Matches or null"
}

LIVE APP DATA:
$contextSnapshot
''',
        ),
      );

      final recentTurns = history.length > 6
          ? history.sublist(history.length - 6)
          : history;
      final promptBuffer = StringBuffer();
      if (recentTurns.isNotEmpty) {
        promptBuffer.writeln('Recent conversation:');
        for (final turn in recentTurns) {
          final role = turn.isUser ? 'User' : 'Assistant';
          promptBuffer.writeln('$role: ${turn.text}');
        }
        promptBuffer.writeln();
      }
      promptBuffer.writeln('Latest user message: $prompt');

      final response = await model.generateContent([
        Content.text(promptBuffer.toString()),
      ]);

      final rawText = response.text?.trim();
      if (rawText == null || rawText.isEmpty) {
        throw StateError('Empty response from Firebase AI Logic');
      }

      lastAiError = null;
      return _parseGeminiJsonReply(
        rawText: rawText,
        hikes: hikes,
        communities: communities,
      );
    } catch (e) {
      final errStr = e.toString();
      final shortErr = errStr.length > 140 ? errStr.substring(0, 140) : errStr;
      if (errStr.toLowerCase().contains('app check') ||
          errStr.toLowerCase().contains('appcheck')) {
        lastAiError =
            'App Check blocked localhost ($shortErr). In Firebase Console → Build → App Check → APIs → Firebase AI Logic, set Unenforce (can take a few minutes to propagate).';
      } else if (errStr.toLowerCase().contains('not enabled') ||
          errStr.toLowerCase().contains('permission') ||
          errStr.toLowerCase().contains('403') ||
          errStr.toLowerCase().contains('api')) {
        lastAiError =
            'Firebase AI Logic API is not enabled or blocked: $shortErr';
      } else {
        lastAiError = 'Gemini unavailable ($shortErr)';
      }
      if (kDebugMode) {
        debugPrint('[AiAssistantService] Firebase AI fallback triggered: $e');
      }
      return respond(
        prompt: prompt,
        hikes: hikes,
        communities: communities,
        rates: rates,
        preferences: preferences,
        peers: peers,
        sourceLabel: 'Local Fallback',
      );
    }
  }

  static AiChatMessage _parseGeminiJsonReply({
    required String rawText,
    required List<Hike> hikes,
    required List<HikingCommunity> communities,
  }) {
    final now = DateTime.now();
    String cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) {
        final validHikeIds = hikes.map((h) => h.id).toSet();
        final validCommIds = communities.map((c) => c.id).toSet();

        final rawHikeId = decoded['suggestedHikeId'] as String?;
        final rawCommId = decoded['suggestedCommunityId'] as String?;
        final rawTab = decoded['suggestedTabIndex'];
        final tabIndex = rawTab is num ? rawTab.toInt() : null;
        final safeTab =
            (tabIndex != null && tabIndex >= 1 && tabIndex <= 4) ? tabIndex : null;

        final rawBullets = decoded['bullets'];
        final bullets = rawBullets is List
            ? rawBullets
                .map((e) => e.toString().trim())
                .where((s) => s.isNotEmpty)
                .take(6)
                .toList()
            : const <String>[];

        final reply = (decoded['reply'] as String?)?.trim();
        return AiChatMessage(
          id: 'ai-${now.millisecondsSinceEpoch}',
          text: (reply != null && reply.isNotEmpty)
              ? reply
              : 'Here is what I found for your hike.',
          isUser: false,
          timestamp: now,
          suggestedHikeId:
              (rawHikeId != null && validHikeIds.contains(rawHikeId))
                  ? rawHikeId
                  : null,
          suggestedCommunityId:
              (rawCommId != null && validCommIds.contains(rawCommId))
                  ? rawCommId
                  : null,
          suggestedTabIndex: safeTab,
          suggestedTabLabel: safeTab != null
              ? (decoded['suggestedTabLabel'] as String?)?.trim()
              : null,
          sourceLabel: 'Gemini AI',
          bulletItems: bullets,
        );
      }
    } catch (_) {
      // Fall through to plain-text Gemini reply if JSON wasn't strictly formatted
    }

    return AiChatMessage(
      id: 'ai-${now.millisecondsSinceEpoch}',
      text: cleaned,
      isUser: false,
      timestamp: now,
      sourceLabel: 'Gemini AI',
    );
  }

  static String _buildContextSnapshot({
    required List<Hike> hikes,
    required List<HikingCommunity> communities,
    required PricingRates rates,
    required HikingPreferences preferences,
    required List<HikerPeer> peers,
  }) {
    final tripSummaries = hikes.map((h) {
      final defaultActIds = h.activities
          .where((a) => a.isIncludedByDefault)
          .map((a) => a.id)
          .toSet();
      final bd2 = PriceBreakdown.calculate(
        roadDistanceKm: h.roadDistanceKm,
        durationDays: h.durationDays,
        nights: h.nights,
        mealsCount: h.mealsCount,
        activities: h.activities,
        config: BookingConfiguration(
          participants: 2,
          vehicleType: h.recommendedVehicle,
          includeRoundTripTransport: true,
          includeEquipment: false,
          guidesCount: 0,
          selectedActivityIds: defaultActIds,
        ),
        rates: rates,
      );
      final bd4 = PriceBreakdown.calculate(
        roadDistanceKm: h.roadDistanceKm,
        durationDays: h.durationDays,
        nights: h.nights,
        mealsCount: h.mealsCount,
        activities: h.activities,
        config: BookingConfiguration(
          participants: 4,
          vehicleType: h.recommendedVehicle,
          includeRoundTripTransport: true,
          includeEquipment: false,
          guidesCount: 0,
          selectedActivityIds: defaultActIds,
        ),
        rates: rates,
      );
      return {
        'id': h.id,
        'title': h.title,
        'region': h.region,
        'difficulty': h.difficulty.label,
        'trailKm': h.distanceKm,
        'roadKmOneWay': h.roadDistanceKm,
        'duration': h.durationText,
        'nights': h.nights,
        'altitudeM': h.altitudeMeters,
        'bestSeason': h.bestSeason,
        'vehicle': h.recommendedVehicle.shortLabel,
        'activities': h.activities.map((a) => a.category.label).toSet().toList(),
        'estPerPerson2HikersNoGuide': bd2.formattedPerPerson,
        'estTotal2HikersNoGuide': bd2.formattedTotal,
        'estPerPerson4HikersNoGuide': bd4.formattedPerPerson,
        'estTotal4HikersNoGuide': bd4.formattedTotal,
      };
    }).toList();

    final peerSummaries = peers
        .map((p) => {
              'name': p.name,
              'city': p.city,
              'experience': p.experience.label,
              'fitness': p.fitness.label,
              'availability': p.availability,
              'difficulty': p.preferredDifficulty.label,
              'interests': p.interests.map((i) => i.label).toList(),
            })
        .toList();

    final commSummaries = communities
        .map((c) => {
              'id': c.id,
              'name': c.name,
              'category': c.category.label,
              'members': c.memberCount,
              'tagline': c.tagline,
            })
        .toList();

    return jsonEncode({
      'userPrefs': preferences.toMap(),
      'rates': {
        'vehiclePerKmPkr': {
          for (final vt in VehicleType.values)
            vt.shortLabel: rates.rateForVehicle(vt).round(),
        },
        'guideDayRatePkr': rates.guideDayRatePkr,
        'guideDefault': 'Optional (0 by default)',
        'serviceFeePercent': rates.serviceFeePercent,
      },
      'trips': tripSummaries,
      'peers': peerSummaries,
      'communities': commSummaries,
    });
  }

  static AiChatMessage respond({
    required String prompt,
    required List<Hike> hikes,
    required List<HikingCommunity> communities,
    required PricingRates rates,
    required HikingPreferences preferences,
    required List<HikerPeer> peers,
    String? sourceLabel,
  }) {
    final q = _normalize(prompt);
    final now = DateTime.now();

    // 0. Casual greetings & quick gratitude
    final isGreeting = RegExp(
      r'^(hi|hey|hello|yo|hiya|salam|assalam|assalamualaikum|aoa|good morning|good evening|good afternoon|whats up|sup)\b',
    ).hasMatch(q);
    if (isGreeting && q.split(' ').length <= 4) {
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'Hey! Ready to plan your next adventure? Tell me what you feel like doing — an easy morning hike, a camping & bonfire trip, exact PKR pricing, packing gear, or finding hiking buddies.',
        isUser: false,
        timestamp: now,
        sourceLabel: sourceLabel,
        bulletItems: const [
          'Say "find beginner hiking buddies"',
          'Say "estimate price for Mushkpuri for 4"',
          'Say "recommend a camping trip with bonfire"',
          'Say "what should I pack for Fairy Meadows"',
        ],
      );
    }
    if (_hasAny(q, ['thank', 'thx', 'shukriya', 'awesome', 'great job'])) {
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text: 'Anytime! Have a safe and amazing hike — ask whenever you need anything else.',
        isUser: false,
        timestamp: now,
        sourceLabel: sourceLabel,
      );
    }

    // Helper flags for intent detection (handles plurals & common typos)
    final asksBeginner = _hasAny(q, [
      'beginner', 'begginer', 'beginer', 'beggner', 'begnr', 'newbie', 'first time', 'starter', 'noob', 'easy hiker',
    ]);
    final asksIntermediate = _hasAny(q, ['intermediate', 'intermidiate', 'moderate']);
    final asksAdvanced = _hasAny(q, ['advanced', 'expert', 'experienced', 'pro hiker', 'hardcore']);
    final asksPeerOrBuddy = _hasAny(q, [
      'match', 'peer', 'buddy', 'buddies', 'buddys', 'friend', 'partner',
      'someone', 'some one', 'some who', 'anyone', 'people', 'hiker',
      'hiking mate', 'companions', 'teammate', 'squad',
    ]);
    final asksGroup = _hasAny(q, ['group', 'crew', 'team', 'form group', 'carpool']);
    final asksPrice = _hasAny(q, [
      'price', 'cost', 'cheap', 'budget', 'how much', 'fare', 'fee', 'rate',
      'transport', 'vehicle', 'jeep', 'hiace', 'coaster', 'sedan', 'guide',
    ]);
    final asksGear = _hasAny(q, [
      'gear', 'pack', 'equip', 'shoe', 'boot', 'jacket', 'bring', 'checklist', 'tent', 'sleeping bag',
    ]);
    final asksCommunity = _hasAny(q, [
      'communit', 'club', 'women', 'female', 'girl', 'ladies', 'sister',
    ]);
    final asksTrail = _hasAny(q, [
      'camp', 'bonfire', 'fire', 'star', 'milky', 'photo', 'easy', 'difficult',
      'hard', 'recommend', 'reccomend', 'suggest', 'plan', 'trail', 'hike', 'trip', 'where',
    ]);

    // 1. Price / budget / transport questions
    if (asksPrice) {
      final matched = _findMentionedHike(q, hikes) ?? hikes.first;
      final paxMatch = RegExp(r'\b([1-9]|1[0-9]|2[0-5])\b').firstMatch(
        q.replaceAll(RegExp(r'trail\s*\d+'), ''),
      );
      final parsedPax = paxMatch != null ? int.tryParse(paxMatch.group(1)!) : null;
      final participants = (parsedPax != null && parsedPax >= 1 && parsedPax <= 25)
          ? parsedPax
          : 2;
      final config = BookingConfiguration(
        participants: participants,
        vehicleType: matched.recommendedVehicle,
        includeRoundTripTransport: true,
        includeEquipment: asksGear,
        guidesCount: q.contains('with guide') || q.contains('add guide') ? 1 : 0,
        selectedActivityIds: matched.activities
            .where((a) => a.isIncludedByDefault)
            .map((a) => a.id)
            .toSet(),
      );
      final bd = PriceBreakdown.calculate(
        roadDistanceKm: matched.roadDistanceKm,
        durationDays: matched.durationDays,
        nights: matched.nights,
        mealsCount: matched.mealsCount,
        activities: matched.activities,
        config: config,
        rates: rates,
      );
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'Here is the live dynamic estimate for "${matched.title}" (${config.participants} hikers, ${matched.recommendedVehicle.shortLabel}, guide ${config.guidesCount == 0 ? "off by default" : "included"}):',
        isUser: false,
        timestamp: now,
        suggestedHikeId: matched.id,
        bulletItems: [
          'Trail distance: ${matched.distanceKm} km (excluded from transport)',
          'Road distance: ${matched.roadDistanceKm} km one-way (${matched.roadDistanceKm * 2} km round-trip)',
          'Transport: ${PriceBreakdown.formatPkr(bd.transportationPkr)} at PKR ${bd.vehicleRatePerKm.round()}/km',
          'Optional Guide: ${PriceBreakdown.formatPkr(bd.guidesPkr)}',
          'Total: ${bd.formattedTotal} (${bd.formattedPerPerson} / person)',
        ],
      );
    }

    // 2. Peer matching (including specific requests like "i want someone who is beginner" or "hiking buddies")
    if (asksPeerOrBuddy ||
        (asksBeginner && !asksTrail && !asksCommunity) ||
        (asksIntermediate && !asksTrail) ||
        (asksAdvanced && !asksTrail)) {
      ExperienceLevel? requestedLevel;
      if (asksBeginner) requestedLevel = ExperienceLevel.beginner;
      if (asksIntermediate) requestedLevel = ExperienceLevel.intermediate;
      if (asksAdvanced) requestedLevel = ExperienceLevel.advanced;

      final filterPrefs = requestedLevel != null
          ? preferences.copyWith(
              experience: requestedLevel,
              preferredDifficulty: requestedLevel == ExperienceLevel.beginner
                  ? HikeDifficulty.easy
                  : (requestedLevel == ExperienceLevel.advanced
                      ? HikeDifficulty.difficult
                      : HikeDifficulty.moderate),
            )
          : preferences;

      var matches = matchPeers(preferences: filterPrefs, peers: peers);
      if (requestedLevel != null) {
        final exact = matches
            .where((m) => m.peer.experience == requestedLevel)
            .toList();
        if (exact.isNotEmpty) matches = exact;
      }
      final top = matches.take(4).toList();
      final heading = requestedLevel != null
          ? 'Here are ${requestedLevel.label.toLowerCase()}-level hiking buddies who match your request:'
          : 'Based on your ${preferences.experience.label} experience, ${preferences.fitness.label.toLowerCase()} pace, and ${preferences.availability.toLowerCase()} availability, here are your top compatible hiking buddies:';

      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text: heading,
        isUser: false,
        timestamp: now,
        suggestedTabIndex: 2,
        suggestedTabLabel: 'Open Peer Matches',
        bulletItems: top
            .map((m) =>
                '${m.peer.name} (${m.peer.city} • ${m.scorePercent}% match) — ${m.peer.experience.label}, ${m.peer.availability}')
            .toList(),
      );
    }

    // 3. Group formation questions
    if (asksGroup) {
      final groups = formCompatibleGroups(
        preferences: preferences,
        peers: peers,
        hikes: hikes,
        rates: rates,
      );
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'I can form compatible hiking squads based on pace, experience, and split transport cost. Here are the suggested groups:',
        isUser: false,
        timestamp: now,
        suggestedTabIndex: 3,
        suggestedTabLabel: 'Open AI Groups',
        bulletItems: groups
            .map((g) =>
                '${g.name} (${g.avgCompatibility}% fit) — ${g.members.length + 1} hikers, est. ${PriceBreakdown.formatPkr(g.estimatedPerPersonPkr)}/pax')
            .toList(),
      );
    }

    // 4. Equipment / packing questions
    if (asksGear) {
      final target = _findMentionedHike(q, hikes) ??
          hikes.firstWhere(
            (h) => h.difficulty == preferences.preferredDifficulty,
            orElse: () => hikes.first,
          );
      final advice = adviseEquipment(
        hike: target,
        selectedActivities: target.activities.map((a) => a.category).toSet(),
        includeOptionalGuide: false,
      );
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'Recommended packing list for "${target.title}" (max altitude ${target.altitudeMeters}m, ${target.nights} nights):',
        isUser: false,
        timestamp: now,
        suggestedHikeId: target.id,
        suggestedTabIndex: 4,
        suggestedTabLabel: 'Open Gear Checklist',
        bulletItems: advice.expand((g) => g.items).take(6).toList(),
      );
    }

    // 5. Community questions
    if (asksCommunity) {
      final target = _hasAny(q, ['women', 'female', 'girl', 'ladies', 'sister'])
          ? communities.firstWhere(
              (c) => c.category == CommunityCategory.femaleHiking,
              orElse: () => communities.first,
            )
          : (asksBeginner
              ? communities.firstWhere(
                  (c) => c.category == CommunityCategory.beginnerHikers,
                  orElse: () => communities.first,
                )
              : communities.first);
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'I recommend checking out "${target.name}" (${target.memberCount} members) — ${target.tagline}. It includes live group chat, photo posts, and RSVP hiking events.',
        isUser: false,
        timestamp: now,
        suggestedCommunityId: target.id,
        bulletItems: target.upcomingTrips
            .take(2)
            .map((t) => '${t.title} — ${t.dateLabel}')
            .toList(),
      );
    }

    // 6. Activity / trail recommendation
    if (asksTrail) {
      final desired = <ActivityCategory>{};
      if (q.contains('camp')) desired.add(ActivityCategory.camping);
      if (q.contains('bonfire') || q.contains('fire')) {
        desired.add(ActivityCategory.bonfire);
      }
      if (q.contains('star') || q.contains('milky')) {
        desired.add(ActivityCategory.stargazing);
      }
      if (q.contains('photo')) desired.add(ActivityCategory.photography);
      final diff = q.contains('easy') || asksBeginner
          ? HikeDifficulty.easy
          : (q.contains('difficult') || q.contains('hard') || asksAdvanced
              ? HikeDifficulty.difficult
              : preferences.preferredDifficulty);

      final plans = planTrips(
        hikes: hikes,
        rates: rates,
        participants: 2,
        maxBudgetPerPersonPkr: preferences.maxBudgetPerPersonPkr * 4,
        preferredDifficulty: diff,
        desiredActivities: desired,
        includeGuide: false,
      );
      final best = plans.first;
      return AiChatMessage(
        id: 'ai-${now.millisecondsSinceEpoch}',
        text:
            'My top recommendation for you is "${best.hike.title}" (${best.hike.difficulty.label}, ${best.hike.durationText}).',
        isUser: false,
        timestamp: now,
        suggestedHikeId: best.hike.id,
        suggestedTabIndex: 1,
        suggestedTabLabel: 'Open Trip Planner',
        bulletItems: [
          ...best.reasons,
          'Trail: ${best.hike.distanceKm} km • Road: ${best.hike.roadDistanceKm} km (1-way)',
          'Est. ${best.breakdown.formattedPerPerson} / person (2 hikers, self-guided)',
        ],
      );
    }

    // Default helpful guide
    final top = hikes.first;
    return AiChatMessage(
      id: 'ai-${now.millisecondsSinceEpoch}',
      text:
          'I am your HikeMate AI Companion! Ask me about trail recommendations, exact PKR prices, packing lists, compatible hiking buddies, or communities.',
      isUser: false,
      timestamp: now,
      sourceLabel: sourceLabel,
      suggestedHikeId: top.id,
      bulletItems: const [
        'Try: "Estimate price for Fairy Meadows for 4 hikers"',
        'Try: "Recommend a camping and bonfire trip"',
        'Try: "What gear should I pack for Miranjani?"',
        'Try: "Find beginner hiking buddies for me"',
      ],
    );
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _hasAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static List<AiPeerMatch> matchPeers({
    required HikingPreferences preferences,
    required List<HikerPeer> peers,
  }) {
    final results = peers.map((peer) {
      int score = 35; // baseline community overlap
      final reasons = <String>[];

      // Experience alignment (max 20)
      final expDiff =
          (peer.experience.index - preferences.experience.index).abs();
      if (expDiff == 0) {
        score += 20;
        reasons.add('Same experience (${peer.experience.label})');
      } else if (expDiff == 1) {
        score += 10;
        reasons.add('Compatible experience');
      }

      // Fitness alignment (max 15)
      final fitDiff = (peer.fitness.index - preferences.fitness.index).abs();
      if (fitDiff == 0) {
        score += 15;
        reasons.add(peer.fitness.label);
      } else if (fitDiff == 1) {
        score += 8;
      }

      // Difficulty preference (max 10)
      if (peer.preferredDifficulty == preferences.preferredDifficulty) {
        score += 10;
        reasons.add('Prefers ${peer.preferredDifficulty.label} trails');
      }

      // Availability (max 10)
      if (peer.availability.toLowerCase() ==
              preferences.availability.toLowerCase() ||
          peer.availability == 'Flexible' ||
          preferences.availability == 'Flexible') {
        score += 10;
        reasons.add('Matches ${peer.availability} schedule');
      }

      // Shared interests (max 10)
      final shared = peer.interests.intersection(preferences.interests);
      if (shared.isNotEmpty) {
        final bonus = (shared.length * 4).clamp(0, 10);
        score += bonus;
        reasons.add(
          'Shares ${shared.map((a) => a.label).take(2).join(' & ')}',
        );
      }

      return AiPeerMatch(
        peer: peer,
        scorePercent: score.clamp(45, 99),
        reasons: reasons.isEmpty ? ['Active HikeMate hiker'] : reasons,
      );
    }).toList();

    results.sort((a, b) => b.scorePercent.compareTo(a.scorePercent));
    return results;
  }

  static List<AiFormedGroup> formCompatibleGroups({
    required HikingPreferences preferences,
    required List<HikerPeer> peers,
    required List<Hike> hikes,
    required PricingRates rates,
  }) {
    final matches = matchPeers(preferences: preferences, peers: peers);
    final groups = <AiFormedGroup>[];

    // Group 1: Easy / Beginner Squad
    final easyMembers = matches
        .where((m) => m.peer.preferredDifficulty == HikeDifficulty.easy)
        .take(4)
        .toList();
    if (easyMembers.isNotEmpty && hikes.isNotEmpty) {
      final trail = hikes.firstWhere(
        (h) => h.difficulty == HikeDifficulty.easy,
        orElse: () => hikes.first,
      );
      groups.add(_buildGroup(
        id: 'ai-grp-easy',
        name: 'Morning Trail Starters',
        theme: 'Easy Pace • Sightseeing & Photos',
        trail: trail,
        members: easyMembers,
        rates: rates,
      ));
    }

    // Group 2: Moderate Campfire & Meadow Crew
    final modMembers = matches
        .where((m) => m.peer.preferredDifficulty == HikeDifficulty.moderate)
        .take(4)
        .toList();
    if (modMembers.isNotEmpty && hikes.isNotEmpty) {
      final trail = hikes.firstWhere(
        (h) => h.difficulty == HikeDifficulty.moderate && h.nights > 0,
        orElse: () => hikes.firstWhere(
          (h) => h.difficulty == HikeDifficulty.moderate,
          orElse: () => hikes.first,
        ),
      );
      groups.add(_buildGroup(
        id: 'ai-grp-mod',
        name: 'Alpine Meadow & Bonfire Crew',
        theme: 'Moderate • Camping & Photography',
        trail: trail,
        members: modMembers,
        rates: rates,
      ));
    }

    // Group 3: High-Altitude Summit Team
    final hardMembers = matches
        .where((m) => m.peer.preferredDifficulty == HikeDifficulty.difficult)
        .take(4)
        .toList();
    if (hardMembers.isNotEmpty && hikes.isNotEmpty) {
      final trail = hikes.firstWhere(
        (h) => h.difficulty == HikeDifficulty.difficult,
        orElse: () => hikes.first,
      );
      groups.add(_buildGroup(
        id: 'ai-grp-hard',
        name: 'Summit Push Expedition',
        theme: 'Difficult • Endurance & Stargazing',
        trail: trail,
        members: hardMembers,
        rates: rates,
      ));
    }

    return groups;
  }

  static AiFormedGroup _buildGroup({
    required String id,
    required String name,
    required String theme,
    required Hike trail,
    required List<AiPeerMatch> members,
    required PricingRates rates,
  }) {
    final pax = members.length + 1; // including current hiker
    final vehicle = pax <= 4
        ? VehicleType.sedan
        : (pax <= 6 ? VehicleType.suv : VehicleType.hiace);
    final config = BookingConfiguration(
      participants: pax,
      vehicleType: trail.recommendedVehicle == VehicleType.jeep4x4
          ? VehicleType.jeep4x4
          : vehicle,
      includeRoundTripTransport: true,
      includeEquipment: false,
      guidesCount: 0, // optional guide remains off by default
      selectedActivityIds: trail.activities
          .where((a) => a.isIncludedByDefault)
          .map((a) => a.id)
          .toSet(),
    );
    final bd = PriceBreakdown.calculate(
      roadDistanceKm: trail.roadDistanceKm,
      durationDays: trail.durationDays,
      nights: trail.nights,
      mealsCount: trail.mealsCount,
      activities: trail.activities,
      config: config,
      rates: rates,
    );
    final avgScore = (members.fold<int>(0, (s, m) => s + m.scorePercent) /
            members.length)
        .round();

    return AiFormedGroup(
      id: id,
      name: name,
      theme: theme,
      suggestedHikeId: trail.id,
      members: members.map((m) => m.peer).toList(),
      avgCompatibility: avgScore,
      suggestedVehicle: config.vehicleType,
      estimatedPerPersonPkr: bd.perPersonPkr,
      summary:
          'Matched ${members.length} compatible hikers for ${trail.title} with split ${config.vehicleType.shortLabel} transport.',
    );
  }

  static List<PlannedTripSuggestion> planTrips({
    required List<Hike> hikes,
    required PricingRates rates,
    required int participants,
    required int maxBudgetPerPersonPkr,
    required HikeDifficulty? preferredDifficulty,
    required Set<ActivityCategory> desiredActivities,
    required bool includeGuide,
  }) {
    final pax = participants < 1 ? 1 : participants;
    final scored = <({int score, PlannedTripSuggestion suggestion})>[];

    for (final hike in hikes) {
      final vehicle = pax <= 4 && hike.recommendedVehicle != VehicleType.jeep4x4
          ? VehicleType.sedan
          : (pax <= 6 ? hike.recommendedVehicle : VehicleType.hiace);

      final selectedIds = hike.activities
          .where((a) =>
              a.isIncludedByDefault || desiredActivities.contains(a.category))
          .map((a) => a.id)
          .toSet();
      if (selectedIds.isEmpty && hike.activities.isNotEmpty) {
        selectedIds.add(hike.activities.first.id);
      }

      final config = BookingConfiguration(
        participants: pax,
        vehicleType: vehicle,
        includeRoundTripTransport: true,
        includeEquipment: false,
        guidesCount: includeGuide ? 1 : 0,
        selectedActivityIds: selectedIds,
      );
      final bd = PriceBreakdown.calculate(
        roadDistanceKm: hike.roadDistanceKm,
        durationDays: hike.durationDays,
        nights: hike.nights,
        mealsCount: hike.mealsCount,
        activities: hike.activities,
        config: config,
        rates: rates,
      );

      int score = 40;
      final reasons = <String>[];

      if (preferredDifficulty == null || hike.difficulty == preferredDifficulty) {
        score += 25;
        reasons.add('${hike.difficulty.label} difficulty match');
      }

      final activityOverlap =
          hike.activityCategories.intersection(desiredActivities);
      if (activityOverlap.isNotEmpty) {
        score += activityOverlap.length * 12;
        reasons.add(
          'Includes ${activityOverlap.map((a) => a.label).join(', ')}',
        );
      }

      if (bd.perPersonPkr <= maxBudgetPerPersonPkr) {
        score += 20;
        reasons.add('Within your budget (${bd.formattedPerPerson}/person)');
      } else {
        score -= 10;
        reasons.add('Above target budget (${bd.formattedPerPerson}/person)');
      }

      scored.add((
        score: score,
        suggestion: PlannedTripSuggestion(
          hike: hike,
          config: config,
          breakdown: bd,
          reasons: reasons.isEmpty ? ['Popular HikeMate destination'] : reasons,
        ),
      ));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.suggestion).toList();
  }

  static List<GearCategoryAdvice> adviseEquipment({
    required Hike hike,
    required Set<ActivityCategory> selectedActivities,
    required bool includeOptionalGuide,
  }) {
    final essentials = <String>[
      'Refillable water flask (${hike.distanceKm >= 8 ? "2L" : "1.5L"}) + electrolytes',
      'Personal ID & emergency contact card',
      'Compact first-aid kit (bandages, blister tape, antiseptic)',
      'Trail snacks (nuts, dates, energy bars)',
    ];
    if (!includeOptionalGuide) {
      essentials.add('Offline trail map & charged power bank (self-guided)');
    }

    final clothing = <String>[
      hike.difficulty == HikeDifficulty.difficult
          ? 'High-ankle waterproof trekking boots'
          : 'Grippy trail shoes with ankle support',
      'Moisture-wicking base layer + extra wool socks',
      hike.altitudeMeters >= 2400
          ? 'Insulated fleece / down jacket & windbreaker'
          : 'Light breathable windbreaker for ridge breeze',
      'Sun cap, UV sunglasses & sunscreen',
    ];

    final groups = <GearCategoryAdvice>[
      GearCategoryAdvice(title: 'Core Essentials', items: essentials),
      GearCategoryAdvice(title: 'Footwear & Clothing', items: clothing),
    ];

    if (hike.nights > 0 || selectedActivities.contains(ActivityCategory.camping)) {
      groups.add(GearCategoryAdvice(
        title: 'Overnight Camping Gear',
        items: [
          hike.altitudeMeters >= 3000
              ? '4-season tent & -10°C rated sleeping bag'
              : '3-season tent & insulated sleeping bag',
          'Sleeping pad / foam mat for ground insulation',
          'Headlamp with spare batteries & warm beanie',
          'Thermos flask for hot camp tea',
        ],
      ));
    }

    final activityGear = <String>[];
    if (selectedActivities.contains(ActivityCategory.bonfire)) {
      activityGear.add('Smoke-tolerant outer jacket & camp mug');
    }
    if (selectedActivities.contains(ActivityCategory.photography)) {
      activityGear.add('Lightweight tripod, spare battery & microfiber cloth');
    }
    if (selectedActivities.contains(ActivityCategory.stargazing)) {
      activityGear.add('Red-light torch mode & warm gloves for clear nights');
    }
    if (hike.elevationGainMeters >= 650) {
      activityGear.add('Twin trekking poles to reduce knee strain on descent');
    }
    if (activityGear.isNotEmpty) {
      groups.add(GearCategoryAdvice(
        title: 'Activity & Altitude Extras',
        items: activityGear,
      ));
    }

    return groups;
  }

  static Hike? _findMentionedHike(String q, List<Hike> hikes) {
    for (final h in hikes) {
      final words = h.title.toLowerCase().split(' ');
      if (words.any((w) => w.length >= 5 && q.contains(w))) {
        return h;
      }
    }
    if (q.contains('trail 3')) {
      return hikes.firstWhere((h) => h.id == 'hike-1', orElse: () => hikes.first);
    }
    if (q.contains('trail 5')) {
      return hikes.firstWhere((h) => h.id == 'hike-3', orElse: () => hikes.first);
    }
    if (q.contains('trail 6') || q.contains('saidpur')) {
      return hikes.firstWhere((h) => h.id == 'hike-5', orElse: () => hikes.first);
    }
    if (q.contains('trail 4')) {
      return hikes.firstWhere((h) => h.id == 'hike-7', orElse: () => hikes.first);
    }
    if (q.contains('fairy')) {
      return hikes.firstWhere((h) => h.id == 'hike-8', orElse: () => hikes.first);
    }
    if (q.contains('ratti')) {
      return hikes.firstWhere((h) => h.id == 'hike-9', orElse: () => hikes.first);
    }
    return null;
  }
}
