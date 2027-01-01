import 'package:flutter/material.dart';
import '../state/hike_state.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_layout.dart';
import 'admin_dashboard_screen.dart';
import 'ai_hub_screen.dart';
import 'auth_screen.dart';
import 'friends_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = HikeScope.of(context);
    final profile = state.userProfile;
    final isAuthenticated = state.isAuthenticated && profile != null;
    final joinedCount = state.joinedHikeIds.length;
    final savedCount = state.savedHikeIds.length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (isAuthenticated)
            IconButton(
              icon: const Icon(Icons.share_outlined, color: AppTheme.forestGreen),
              tooltip: 'Share Profile',
              onPressed: () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('HikeMate profile link copied!'),
                      duration: Duration(seconds: 3),
                      persist: false,
                    ),
                  );
              },
            ),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 880,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          physics: const BouncingScrollPhysics(),
          child: Column(
          children: [
            // User Header Card (Dynamic Firebase User OR Guest Prompt)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderSubtle),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: isAuthenticated
                            ? AppTheme.forestGreen
                            : AppTheme.sageGreen,
                        child: isAuthenticated
                            ? Text(
                                profile.avatarInitials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : const Icon(
                                Icons.person_outline_rounded,
                                size: 42,
                                color: AppTheme.forestGreen,
                              ),
                      ),
                      if (isAuthenticated)
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAuthenticated ? profile.name : 'Guest Profile',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAuthenticated ? profile.role : 'Not signed in',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.forestGreen,
                    ),
                  ),
                  if (isAuthenticated && profile.location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          profile.location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    isAuthenticated
                        ? (profile.bio.isNotEmpty
                            ? profile.bio
                            : 'Tap "Edit Profile" to add your hiking bio.')
                        : 'Sign in or create an account to view your profile, save favorite trails, and sync trip bookings across devices.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Firebase Cloud Sync Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: state.isAuthenticated
                          ? AppTheme.sageGreen
                          : AppTheme.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: state.isAuthenticated
                            ? AppTheme.forestGreen.withValues(alpha: 0.25)
                            : AppTheme.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          state.isFirebaseConnected
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          size: 14,
                          color: state.isFirebaseConnected
                              ? AppTheme.forestGreen
                              : AppTheme.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            state.isAuthenticated
                                ? 'Synced • ${state.currentUserEmail}'
                                : (state.isFirebaseConnected
                                    ? 'Guest Mode • Cloud Catalog Live'
                                    : 'Local Fallback Mode'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Auth & Edit Profile Actions
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (!state.isAuthenticated) ...[
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AuthScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.login_rounded, size: 17),
                          label: const Text('Sign In'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AuthScreen(startInSignUp: true),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_add_outlined, size: 17),
                          label: const Text('Create Account'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                        ),
                      ] else ...[
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showEditProfileSheet(context, state),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit Profile'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await state.signOut();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Signed out successfully.'),
                                  duration: Duration(seconds: 3),
                                  persist: false,
                                ),
                              );
                          },
                          icon: const Icon(Icons.logout_rounded,
                              size: 16, color: AppTheme.crimsonAlert),
                          label: const Text(
                            'Sign Out',
                            style: TextStyle(color: AppTheme.crimsonAlert),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.crimsonAlert),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Statistics Row (Joined, Saved, Kilometers, Elevation)
            Row(
              children: [
                _buildStatCard(
                  label: 'Joined Hikes',
                  value: joinedCount.toString(),
                  icon: Icons.hiking_rounded,
                  color: AppTheme.forestGreen,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  label: 'Saved Hikes',
                  value: savedCount.toString(),
                  icon: Icons.bookmark_rounded,
                  color: AppTheme.earthAmber,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildStatCard(
                  label: 'Trail Distance',
                  value: state.formatDistance(profile?.totalKmHiked ?? 0.0),
                  icon: Icons.straighten_rounded,
                  color: AppTheme.forestGreenLight,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  label: 'Communities',
                  value: '${state.joinedCommunities.length}',
                  icon: Icons.groups_rounded,
                  color: AppTheme.mintAccent,
                ),
              ],
            ),
            const SizedBox(height: 22),

            // AI & Social Shortcuts
            _buildSectionHeader('AI & Social'),
            const SizedBox(height: 10),
            Material(
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded,
                          color: AppTheme.forestGreen, size: 20),
                    ),
                    title: const Text(
                      'HikeMate AI Hub',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Companion chat, planner, peer match, groups & gear advisor',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AiHubScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, color: AppTheme.borderSubtle),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.people_outline_rounded,
                          color: AppTheme.forestGreen, size: 20),
                    ),
                    title: const Text(
                      'Friends & Connections',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${state.connectedFriends.length} connected • Discover compatible hikers',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FriendsScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Admin & Platform Management Section
            _buildSectionHeader('Platform Management'),
            const SizedBox(height: 10),
            Material(
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.forestGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Admin Dashboard',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Manage trips, galleries, activities, pricing rates & communities',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AdminDashboardScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Settings & Preferences Section
            _buildSectionHeader('Preferences & Settings'),
            const SizedBox(height: 10),
            Material(
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    value: state.offlineMapsEnabled,
                    onChanged: (val) => state.toggleOfflineMaps(val),
                    activeThumbColor: AppTheme.forestGreen,
                    title: const Text(
                      'Offline Trail Cache',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Store Margalla & Galiyat route info locally',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.download_done_rounded, color: AppTheme.forestGreen, size: 20),
                    ),
                  ),
                  const Divider(height: 1, indent: 56, color: AppTheme.borderSubtle),
                  SwitchListTile(
                    value: state.trailNotificationsEnabled,
                    onChanged: (val) => state.toggleTrailNotifications(val),
                    activeThumbColor: AppTheme.forestGreen,
                    title: const Text(
                      'Trail & Weather Alerts',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Receive departure reminders and weather forecasts',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.notifications_active_outlined, color: AppTheme.forestGreen, size: 20),
                    ),
                  ),
                  const Divider(height: 1, indent: 56, color: AppTheme.borderSubtle),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.straighten_outlined, color: AppTheme.forestGreen, size: 20),
                    ),
                    title: const Text(
                      'Distance Unit',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      state.distanceUnit,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => _showUnitPicker(context, state),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Safety & Support Section
            _buildSectionHeader('Safety & Support'),
            const SizedBox(height: 10),
            Material(
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.emergency_outlined, color: AppTheme.forestGreen, size: 20),
                    ),
                    title: const Text(
                      'Margalla Emergency Numbers',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'IWMB Rangers & Rescue 1122 Helplines',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => _showEmergencyDialog(context),
                  ),
                  const Divider(height: 1, indent: 56, color: AppTheme.borderSubtle),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.sageGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.info_outline_rounded, color: AppTheme.forestGreen, size: 20),
                    ),
                    title: const Text(
                      'About HikeMate',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Version 1.0.0 • Islamabad Trail Companion',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => _showAboutAppDialog(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnitPicker(BuildContext context, HikeState state) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Distance Unit',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Kilometers (km)'),
                trailing: state.distanceUnit.startsWith('Kilometers')
                    ? const Icon(Icons.check, color: AppTheme.forestGreen)
                    : null,
                onTap: () {
                  state.setDistanceUnit('Kilometers (km)');
                  Navigator.of(ctx).pop();
                },
              ),
              ListTile(
                title: const Text('Miles (mi)'),
                trailing: state.distanceUnit.startsWith('Miles')
                    ? const Icon(Icons.check, color: AppTheme.forestGreen)
                    : null,
                onTap: () {
                  state.setDistanceUnit('Miles (mi)');
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppTheme.forestGreen),
            SizedBox(width: 8),
            Text('Safety & Contacts'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Rescue 1122: Emergency Medical & Evacuation', style: TextStyle(fontSize: 13, height: 1.5)),
            Text('• IWMB Control: +92 51 9260178 (Margalla Rangers)', style: TextStyle(fontSize: 13, height: 1.5)),
            Text('• Islamabad Police Emergency: 15', style: TextStyle(fontSize: 13, height: 1.5)),
            SizedBox(height: 12),
            Text(
              'Always stay on marked trails and keep adequate water while hiking the Margalla Ridge.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileSheet(BuildContext context, HikeState state) {
    final profile = state.userProfile;
    if (profile == null) return;
    final nameCtrl = TextEditingController(text: profile.name);
    final locCtrl = TextEditingController(text: profile.location);
    final bioCtrl = TextEditingController(text: profile.bio);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(labelText: 'City / Region'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bioCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Bio'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  state.updateUserProfile(
                    name: nameCtrl.text,
                    location: locCtrl.text,
                    bio: bioCtrl.text,
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Save Profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutAppDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.terrain_rounded, color: AppTheme.forestGreen),
            SizedBox(width: 8),
            Text('HikeMate v1.0.0'),
          ],
        ),
        content: const Text(
          'HikeMate is your complete hiking & adventure platform covering Margalla Hills, Galiyat, Neelum Valley, and Gilgit-Baltistan.\n\nIncludes destination galleries, transparent dynamic trip pricing, hiking communities, and an admin pricing dashboard.',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
