import 'package:flutter/material.dart';
import '../models/hike.dart';
import '../models/pricing.dart';
import '../models/social.dart';
import '../services/ai_assistant_service.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/responsive_layout.dart';
import 'community_detail_screen.dart';
import 'group_chat_screen.dart';
import 'hike_details_screen.dart';

class AiHubScreen extends StatefulWidget {
  final int initialTab;
  final String? initialGearHikeId;

  const AiHubScreen({
    super.key,
    this.initialTab = 0,
    this.initialGearHikeId,
  });

  @override
  State<AiHubScreen> createState() => _AiHubScreenState();
}

class _AiHubScreenState extends State<AiHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4),
    );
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
            Text('HikeMate AI'),
            Text(
              'Companion • Planner • Peer Match • Groups • Gear',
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
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(Icons.auto_awesome_rounded, size: 17), text: 'Companion'),
            Tab(icon: Icon(Icons.map_outlined, size: 17), text: 'Planner'),
            Tab(icon: Icon(Icons.people_outline_rounded, size: 17), text: 'Matches'),
            Tab(icon: Icon(Icons.groups_2_outlined, size: 17), text: 'Groups'),
            Tab(icon: Icon(Icons.backpack_outlined, size: 17), text: 'Gear'),
          ],
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 960,
        child: TabBarView(
          controller: _tabController,
          children: [
            _CompanionTab(
              state: state,
              onSwitchTab: (idx) => _tabController.animateTo(idx),
            ),
            _PlannerTab(state: state),
            _PeerMatchesTab(state: state),
            _GroupFormationTab(state: state),
            _EquipmentAdvisorTab(
              state: state,
              initialHikeId: widget.initialGearHikeId,
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// TAB 1: AI HIKING COMPANION (CHATBOT)
// ===========================================================================
class _CompanionTab extends StatefulWidget {
  final HikeState state;
  final ValueChanged<int> onSwitchTab;
  const _CompanionTab({
    required this.state,
    required this.onSwitchTab,
  });

  @override
  State<_CompanionTab> createState() => _CompanionTabState();
}

class _CompanionTabState extends State<_CompanionTab> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      Future.delayed(const Duration(milliseconds: 260), () {
        if (!mounted || !_scrollCtrl.hasClients) return;
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      });
    });
  }

  Future<void> _sendPrompt(String text) async {
    if (text.trim().isEmpty) return;
    _ctrl.clear();
    final sendFuture = widget.state.sendAiChatMessage(text);
    _scrollToBottom();
    await sendFuture;
    if (!mounted) return;
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final messages = state.aiChatMessages;
    final prompts = const [
      'Price for Fairy Meadows for 4',
      'Recommend camping & bonfire',
      'Gear for Miranjani',
      'Find hiking buddies',
    ];

    final aiError = AiAssistantService.lastAiError;

    return Column(
      children: [
        if (aiError != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.amberLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.earthAmber.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 16, color: AppTheme.earthAmber),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    aiError,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ClipRect(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              itemCount: messages.length + (state.isAiTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (state.isAiTyping && index == messages.length) {
                  return _buildTypingBubble();
                }
                final msg = messages[index];
                return _buildBubble(context, state, msg);
              },
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: prompts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) => ActionChip(
              label: Text(prompts[idx], style: const TextStyle(fontSize: 11.5)),
              onPressed: () => _sendPrompt(prompts[idx]),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendPrompt,
                    decoration: const InputDecoration(
                      hintText: 'Ask about trails, prices, gear, peers...',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.forestGreen,
                  ),
                  onPressed: state.isAiTyping
                      ? null
                      : () => _sendPrompt(_ctrl.text),
                  icon: state.isAiTyping
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded,
                          color: Colors.white, size: 19),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.forestGreen,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'HikeMate AI is thinking...',
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(
      BuildContext context, HikeState state, AiChatMessage msg) {
    final isUser = msg.isUser;
    final suggestedHike = msg.suggestedHikeId != null
        ? state.findHikeById(msg.suggestedHikeId!)
        : null;
    final suggestedComm = msg.suggestedCommunityId != null
        ? state.communities
            .where((c) => c.id == msg.suggestedCommunityId)
            .firstOrNull
        : null;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.forestGreen : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: isUser ? null : Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome_rounded,
                        size: 14, color: AppTheme.forestGreen),
                    const SizedBox(width: 4),
                    const Text(
                      'HikeMate AI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                    if (msg.sourceLabel != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.sageGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          msg.sourceLabel!,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.forestGreenDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            Text(
              msg.text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: isUser ? Colors.white : AppTheme.textPrimary,
              ),
            ),
            if (msg.bulletItems.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...msg.bulletItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(
                            color: AppTheme.forestGreen,
                            fontWeight: FontWeight.w800,
                          )),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (msg.suggestedTabIndex != null) ...[
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => widget.onSwitchTab(msg.suggestedTabIndex!),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 9),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                label: Text(msg.suggestedTabLabel ?? 'Open Tab'),
              ),
            ],
            if (suggestedHike != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HikeDetailsScreen(hike: suggestedHike),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: Text('Open ${suggestedHike.title}'),
              ),
            ],
            if (suggestedComm != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CommunityDetailScreen(communityId: suggestedComm.id),
                    ),
                  );
                },
                icon: const Icon(Icons.groups_rounded, size: 15),
                label: Text('View ${suggestedComm.name}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// TAB 2: AI HIKING PLANNER
// ===========================================================================
class _PlannerTab extends StatefulWidget {
  final HikeState state;
  const _PlannerTab({required this.state});

  @override
  State<_PlannerTab> createState() => _PlannerTabState();
}

class _PlannerTabState extends State<_PlannerTab> {
  int _participants = 2;
  double _budgetPerPerson = 6500;
  HikeDifficulty? _difficulty;
  final Set<ActivityCategory> _activities = {ActivityCategory.hiking};
  bool _includeGuide = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final plans = AiAssistantService.planTrips(
      hikes: state.allHikes,
      rates: state.pricingRates,
      participants: _participants,
      maxBudgetPerPersonPkr: _budgetPerPerson.round(),
      preferredDifficulty: _difficulty,
      desiredActivities: _activities,
      includeGuide: _includeGuide,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Material(
          color: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Plan Your Ideal Trip',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Group Size',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: _participants > 1
                              ? () => setState(() => _participants--)
                              : null,
                        ),
                        Text('$_participants',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _participants < 14
                              ? () => setState(() => _participants++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Max Budget / person',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      PriceBreakdown.formatPkr(_budgetPerPerson.round()),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _budgetPerPerson,
                  min: 1000,
                  max: 30000,
                  divisions: 29,
                  activeColor: AppTheme.forestGreen,
                  onChanged: (v) => setState(() => _budgetPerPerson = v),
                ),
                const Text('Difficulty',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Any'),
                      selected: _difficulty == null,
                      onSelected: (_) => setState(() => _difficulty = null),
                    ),
                    ...HikeDifficulty.values.map(
                      (d) => ChoiceChip(
                        label: Text(d.label),
                        selected: _difficulty == d,
                        onSelected: (_) => setState(() => _difficulty = d),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Desired Activities',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ActivityCategory.values.map((cat) {
                    final selected = _activities.contains(cat);
                    return FilterChip(
                      label: Text(cat.label),
                      selected: selected,
                      onSelected: (_) => setState(() {
                        if (selected && _activities.length > 1) {
                          _activities.remove(cat);
                        } else {
                          _activities.add(cat);
                        }
                      }),
                    );
                  }).toList(),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _includeGuide,
                  activeThumbColor: AppTheme.forestGreen,
                  title: const Text('Include Optional Guide',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  onChanged: (v) => setState(() => _includeGuide = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Top AI Trail Recommendations',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...plans.take(4).map((p) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DifficultyBadge(difficulty: p.hike.difficulty, compact: true),
                    const Spacer(),
                    Text(
                      '${p.breakdown.formattedPerPerson} / person',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  p.hike.title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Trail ${state.formatDistance(p.hike.distanceKm)} • Road ${state.formatDistance(p.hike.roadDistanceKm)} • ${p.config.vehicleType.shortLabel}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: p.reasons
                      .map((r) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.sageGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              r,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.forestGreenDark,
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HikeDetailsScreen(
                            hike: p.hike,
                            initialConfig: p.config,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Open Trip with This Plan'),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ===========================================================================
// TAB 3: AI PEER MATCHING
// ===========================================================================
class _PeerMatchesTab extends StatelessWidget {
  final HikeState state;
  const _PeerMatchesTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final prefs = state.hikingPreferences;
    final matches = state.peerMatches;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        // Editable Preferences Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Matching Profile',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ExperienceLevel>(
                      initialValue: prefs.experience,
                      decoration: const InputDecoration(
                        labelText: 'Experience',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: ExperienceLevel.values
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e.label),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          state.updateHikingPreferences(
                            prefs.copyWith(experience: v),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<FitnessLevel>(
                      initialValue: prefs.fitness,
                      decoration: const InputDecoration(
                        labelText: 'Fitness',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: FitnessLevel.values
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(f.label, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          state.updateHikingPreferences(
                            prefs.copyWith(fitness: v),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: prefs.availability,
                decoration: const InputDecoration(
                  labelText: 'Availability',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: const ['Weekends', 'Mornings', 'Flexible']
                    .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    state.updateHikingPreferences(
                      prefs.copyWith(availability: v),
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ActivityCategory.values.map((cat) {
                  final selected = prefs.interests.contains(cat);
                  return FilterChip(
                    label: Text(cat.label, style: const TextStyle(fontSize: 11)),
                    selected: selected,
                    onSelected: (_) {
                      final next = Set<ActivityCategory>.from(prefs.interests);
                      if (selected && next.length > 1) {
                        next.remove(cat);
                      } else {
                        next.add(cat);
                      }
                      state.updateHikingPreferences(
                        prefs.copyWith(interests: next),
                      );
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Top Compatible Hikers',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...matches.map((m) {
          final isFriend = m.peer.friendStatus == FriendStatus.connected;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.forestGreen,
                      child: Text(
                        m.peer.avatarInitials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.peer.name,
                              style: const TextStyle(
                                  fontSize: 14.5, fontWeight: FontWeight.w700)),
                          Text(
                            '${m.peer.city} • ${m.peer.experience.label} • ${m.peer.availability}',
                            style: const TextStyle(
                                fontSize: 11.5, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${m.scorePercent}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.forestGreenDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: m.reasons
                      .map((r) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceMuted,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(r,
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600)),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: isFriend
                      ? OutlinedButton.icon(
                          onPressed: () => state.removeFriend(m.peer.id),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Connected'),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => state.sendFriendRequest(m.peer.id),
                          icon: const Icon(Icons.person_add_outlined, size: 16),
                          label: const Text('Connect'),
                        ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ===========================================================================
// TAB 4: AI GROUP FORMATION
// ===========================================================================
class _GroupFormationTab extends StatelessWidget {
  final HikeState state;
  const _GroupFormationTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final groups = state.formedGroups;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.forestGreen,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI Compatible Group Formation',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Cluster compatible hikers by pace, experience, and interests — with automatic vehicle selection and split cost per person.',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.forestGreenDark,
                ),
                onPressed: state.generateAiGroups,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(groups.isEmpty
                    ? 'Form Compatible Groups'
                    : 'Regenerate Groups'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (groups.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'Tap "Form Compatible Groups" to generate hiking squads tailored to your profile.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          )
        else
          ...groups.map((g) {
            final trail = state.findHikeById(g.suggestedHikeId);
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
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
                      Expanded(
                        child: Text(
                          g.name,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.sageGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${g.avgCompatibility}% fit',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.forestGreenDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(g.theme,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.forestGreen,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(g.summary,
                      style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                          height: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: g.members
                        .map((m) => Chip(
                              avatar: CircleAvatar(
                                backgroundColor: AppTheme.forestGreen,
                                child: Text(m.avatarInitials,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 10)),
                              ),
                              label: Text(m.name,
                                  style: const TextStyle(fontSize: 11)),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Est. ${PriceBreakdown.formatPkr(g.estimatedPerPersonPkr)} / person • ${g.suggestedVehicle.shortLabel} • Self-guided',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.forestGreenDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!g.isJoined)
                        ElevatedButton.icon(
                          onPressed: () => state.toggleJoinFormedGroup(g.id),
                          icon: const Icon(Icons.group_add_outlined, size: 16),
                          label: const Text('Join Group'),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => GroupChatScreen(
                                  groupId: g.id,
                                  groupName: g.name,
                                  subtitle: '${g.members.length + 1} members',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat_outlined, size: 16),
                          label: const Text('Open Group Chat'),
                        ),
                      if (trail != null)
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => HikeDetailsScreen(hike: trail),
                              ),
                            );
                          },
                          child: const Text('View Trail'),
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
}

// ===========================================================================
// TAB 5: AI EQUIPMENT ADVISOR
// ===========================================================================
class _EquipmentAdvisorTab extends StatefulWidget {
  final HikeState state;
  final String? initialHikeId;

  const _EquipmentAdvisorTab({
    required this.state,
    this.initialHikeId,
  });

  @override
  State<_EquipmentAdvisorTab> createState() => _EquipmentAdvisorTabState();
}

class _EquipmentAdvisorTabState extends State<_EquipmentAdvisorTab> {
  String? _selectedHikeId;
  bool _includeGuide = false;
  final Set<String> _checkedItems = {};

  @override
  void initState() {
    super.initState();
    _selectedHikeId = widget.initialHikeId;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state.allHikes.isEmpty) {
      return const Center(child: Text('No destinations available.'));
    }
    final hike = (_selectedHikeId != null
            ? state.findHikeById(_selectedHikeId!)
            : null) ??
        state.allHikes.first;
    final advice = AiAssistantService.adviseEquipment(
      hike: hike,
      selectedActivities: hike.activityCategories,
      includeOptionalGuide: _includeGuide,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Material(
          color: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Equipment Advisor',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: hike.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Destination'),
                  items: state.allHikes
                      .map((h) => DropdownMenuItem(
                            value: h.id,
                            child: Text(h.title, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _selectedHikeId = v;
                    _checkedItems.clear();
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  'Max alt: ${hike.altitudeMeters}m • ${hike.difficulty.label} • ${hike.nights} nights • Best: ${hike.bestSeason}',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppTheme.textSecondary),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _includeGuide,
                  activeThumbColor: AppTheme.forestGreen,
                  title: const Text('Hiking with Optional Guide',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  onChanged: (v) => setState(() => _includeGuide = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...advice.map((cat) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Text(
                        cat.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.forestGreenDark,
                        ),
                      ),
                    ),
                    ...cat.items.map((item) {
                      final checked = _checkedItems.contains(item);
                      return CheckboxListTile(
                        dense: true,
                        value: checked,
                        activeColor: AppTheme.forestGreen,
                        onChanged: (_) => setState(() {
                          if (checked) {
                            _checkedItems.remove(item);
                          } else {
                            _checkedItems.add(item);
                          }
                        }),
                        title: Text(
                          item,
                          style: TextStyle(
                            fontSize: 13,
                            decoration:
                                checked ? TextDecoration.lineThrough : null,
                            color: checked
                                ? AppTheme.textMuted
                                : AppTheme.textPrimary,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}
