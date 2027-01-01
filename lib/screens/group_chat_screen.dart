import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/social.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/hike_image.dart';
import '../widgets/responsive_layout.dart';

/// Embeddable group chat body (used inside CommunityDetailScreen tab & full-screen AI group chat).
class GroupChatPanel extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupChatPanel({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupChatPanel> createState() => _GroupChatPanelState();
}

class _GroupChatPanelState extends State<GroupChatPanel> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  String? _selectedPhotoUrl;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send(HikeState state) {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && _selectedPhotoUrl == null) return;
    state.sendGroupMessage(
      widget.groupId,
      text,
      photoUrl: _selectedPhotoUrl,
    );
    _msgCtrl.clear();
    setState(() => _selectedPhotoUrl = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _pickPhoto() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Share Trail Photo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: SeedData.curatedStockPhotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final photo = SeedData.curatedStockPhotos[i];
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedPhotoUrl = photo.url);
                      Navigator.of(ctx).pop();
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: HikeImage(
                        imageUrl: photo.url,
                        title: photo.caption,
                        width: 112,
                        height: 86,
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final messages = state.getGroupMessages(widget.groupId);
    final myName = state.displayUserName;

    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 44,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Start chatting with ${widget.groupName}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Coordinate carpools, gear, trail conditions, and meetup times.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    if (msg.isSystem) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.sageGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            msg.text,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.forestGreenDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }
                    final isMine = msg.senderName == myName;
                    return _buildBubble(msg, isMine);
                  },
                ),
        ),
        if (_selectedPhotoUrl != null)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            color: AppTheme.surface,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: HikeImage(
                    imageUrl: _selectedPhotoUrl!,
                    title: 'Selected photo',
                    width: 56,
                    height: 42,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Photo attached',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(() => _selectedPhotoUrl = null),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                IconButton(
                  onPressed: _pickPhoto,
                  tooltip: 'Attach Photo',
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: AppTheme.forestGreen,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(state),
                    decoration: const InputDecoration(
                      hintText: 'Message group...',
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
                  onPressed: () => _send(state),
                  icon: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 19),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(ChatMessage msg, bool isMine) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) ...[
            CircleAvatar(
              radius: 15,
              backgroundColor: AppTheme.forestGreen,
              child: Text(
                msg.senderInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: isMine ? AppTheme.forestGreen : AppTheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMine ? 16 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 16),
                ),
                border: isMine
                    ? null
                    : Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        msg.senderName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.forestGreen,
                        ),
                      ),
                    ),
                  if (msg.photoUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: HikeImage(
                        imageUrl: msg.photoUrl!,
                        title: msg.senderName,
                        width: 210,
                        height: 130,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.38,
                      color: isMine ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    msg.timeLabel,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: isMine ? Colors.white70 : AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GroupChatScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String? subtitle;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(groupName),
            if (subtitle != null)
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 860,
        child: GroupChatPanel(groupId: groupId, groupName: groupName),
      ),
    );
  }
}
