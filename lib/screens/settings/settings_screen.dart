import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/app_state.dart';
import '../../utils/colors.dart';
import '../../widgets/theme_switcher.dart';
import '../../widgets/shared_widgets.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onLogout;
  final VoidCallback onChanged;
  const SettingsScreen({super.key, required this.onLogout, required this.onChanged});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _privateAccount = false;
  bool _showOnLeaderboard = true;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    final user = AppState.currentUser;
    if (user != null) {
      _privateAccount = user.isPrivate;
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: BK.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log Out',
            style: TextStyle(color: BK.text, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to log out?',
            style: TextStyle(color: BK.sub)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: BK.sub)),
          ),
          TextButton(
            onPressed: () async {
              // Close dialog
              Navigator.pop(context);

              // Show loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Logging out...'),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              try {
                // Close settings screen
                if (mounted) {
                  Navigator.pop(context); // Close loading dialog
                  Navigator.pop(context); // Close settings screen
                }

                // Call logout callback
                widget.onLogout();
              } catch (e) {
                print('Logout error: $e');
                if (mounted) {
                  Navigator.pop(context); // Close loading dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: BK.card,
                      content: Text(
                        'Error logging out: $e',
                        style: TextStyle(color: BK.error),
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Log Out', style: TextStyle(color: BK.error)),
          ),
        ],
      ),
    );
  }

  void _showChangePassword() {
    final _oldCtrl = TextEditingController();
    final _newCtrl = TextEditingController();
    final _confCtrl = TextEditingController();
    bool _obscureOld = true;
    bool _obscureNew = true;
    bool _obscureConf = true;
    String? _err;
    bool _saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: BK.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: BK.border,
                        borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              Text('Change Password',
                  style: TextStyle(
                      color: BK.text, fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Enter your current password then choose a new one.',
                  style: TextStyle(color: BK.sub, fontSize: 13)),
              const SizedBox(height: 20),

              const Label('Current Password'),
              Field(
                controller: _oldCtrl,
                hint: '••••••••',
                icon: Icons.lock,
                obscure: _obscureOld,
                suffix: GestureDetector(
                  onTap: () => setS(() => _obscureOld = !_obscureOld),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(
                        _obscureOld ? Icons.visibility_off : Icons.visibility,
                        color: BK.sub, size: 16),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              const Label('New Password'),
              Field(
                controller: _newCtrl,
                hint: 'Min. 6 characters',
                icon: Icons.lock_open,
                obscure: _obscureNew,
                suffix: GestureDetector(
                  onTap: () => setS(() => _obscureNew = !_obscureNew),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(
                        _obscureNew ? Icons.visibility_off : Icons.visibility,
                        color: BK.sub, size: 16),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              const Label('Confirm New Password'),
              Field(
                controller: _confCtrl,
                hint: 'Re-enter new password',
                icon: Icons.lock,
                obscure: _obscureConf,
                suffix: GestureDetector(
                  onTap: () => setS(() => _obscureConf = !_obscureConf),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(
                        _obscureConf ? Icons.visibility_off : Icons.visibility,
                        color: BK.sub, size: 16),
                  ),
                ),
              ),

              if (_err != null) ...[
                const SizedBox(height: 12),
                ErrorBox(_err!),
              ],

              const SizedBox(height: 20),
              GradientButton(
                label: 'Update Password',
                loading: _saving,
                onTap: () async {
                  if (_oldCtrl.text.length < 6) {
                    setS(() => _err = 'Current password must be at least 6 characters.');
                    return;
                  }
                  if (_newCtrl.text.length < 6) {
                    setS(() => _err = 'New password must be at least 6 characters.');
                    return;
                  }
                  if (_newCtrl.text != _confCtrl.text) {
                    setS(() => _err = 'New passwords do not match.');
                    return;
                  }
                  setS(() { _saving = true; _err = null; });
                  await Future.delayed(const Duration(milliseconds: 500));
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      backgroundColor: BK.card,
                      content: Row(children: [
                        const Icon(Icons.check_circle, color: BK.success),
                        const SizedBox(width: 10),
                        Text('Password updated successfully!',
                            style: TextStyle(color: BK.text)),
                      ]),
                    ));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: BK.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [BK.accent, BK.pink],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.games, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            Text('BLYNK',
                style: TextStyle(color: BK.text, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version 1.0.0',
                style: TextStyle(
                    color: BK.accent, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('The Social Platform for Gamers.\n\nShare your highlights, climb the leaderboard, and connect with fellow gamers.',
                style: TextStyle(color: BK.sub, fontSize: 13, height: 1.6)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: BK.accent)),
          ),
        ],
      ),
    );
  }

  void _showSwitchAccount() {
    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final accounts = AppState.otherUsers;
          final currentUser = AppState.currentUser;

          return Padding(
            padding: EdgeInsets.fromLTRB(
                24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                          color: BK.border,
                          borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 16),
                Text('Switch Account',
                    style: TextStyle(
                        color: BK.text, fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Select an account to switch to.',
                    style: TextStyle(color: BK.sub, fontSize: 13)),
                const SizedBox(height: 16),

                if (currentUser != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BK.accent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BK.accent.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                                colors: [BK.accent, BK.pink],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight),
                          ),
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(currentUser.username,
                                  style: TextStyle(
                                      color: BK.text,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)),
                              Text(currentUser.handle,
                                  style: TextStyle(color: BK.sub, fontSize: 12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: BK.accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('Active',
                              style: TextStyle(
                                  color: BK.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                if (accounts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.group,
                              size: 36, color: BK.sub.withOpacity(0.3)),
                          const SizedBox(height: 12),
                          Text('No other accounts registered.',
                              style: TextStyle(color: BK.sub, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('Log out and sign up to add another.',
                              style: TextStyle(color: BK.sub, fontSize: 12)),
                        ],
                      ),
                    ),
                  )
                else
                  ...accounts.map((u) => GestureDetector(
                    onTap: () {
                      AppState.switchTo(u);
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                      widget.onChanged();
                      widget.onLogout();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BK.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: BK.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                  colors: [
                                    BK.sub.withOpacity(0.6),
                                    BK.sub.withOpacity(0.2)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight),
                            ),
                            child: const Icon(Icons.person,
                                color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.username,
                                    style: TextStyle(
                                        color: BK.text,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                Text(u.handle,
                                    style: TextStyle(
                                        color: BK.sub, fontSize: 12)),
                              ],
                            ),
                          ),
                          Icon(Icons.switch_account,
                              size: 16, color: BK.accent),
                        ],
                      ),
                    ),
                  )),

                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSection(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
    child: Text(title.toUpperCase(),
        style: TextStyle(
            color: BK.sub, fontSize: 11,
            fontWeight: FontWeight.w700, letterSpacing: 1.2)),
  );

  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool destructive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: BK.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: destructive ? BK.error.withOpacity(0.3) : BK.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: (destructive ? BK.error : iconColor).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  size: 16, color: destructive ? BK.error : iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        color: destructive ? BK.error : BK.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      )),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(color: BK.sub, fontSize: 12)),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing
            else if (onTap != null && !destructive)
              Icon(Icons.chevron_right, color: BK.sub, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppState.currentUser;

    if (user == null) {
      return Scaffold(  // Removed const
        backgroundColor: BK.bg,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: BK.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BK.border),
            ),
            child: Icon(Icons.arrow_back_ios_new, color: BK.sub, size: 16),
          ),
        ),
        title: Text('Settings',
            style: TextStyle(color: BK.text, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: BK.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BK.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        colors: [BK.accent, BK.pink],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                  ),
                  child: const Icon(Icons.person,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.username,
                          style: TextStyle(
                              color: BK.text, fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(user.handle,
                          style: TextStyle(color: BK.sub, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(user.email,
                          style: TextStyle(color: BK.sub, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          _buildSection('Account'),
          _buildTile(
            icon: Icons.person,
            iconColor: BK.accent,
            title: 'Edit Profile',
            subtitle: 'Update your name, handle, bio & games',
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    onSaved: () {
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              );
              if (updated == true && mounted) {
                setState(() {});
                widget.onChanged();
              }
            },
          ),
          _buildTile(
            icon: Icons.lock,
            iconColor: BK.cyan,
            title: 'Change Password',
            subtitle: 'Update your account password',
            onTap: _showChangePassword,
          ),
          _buildTile(
            icon: Icons.email,
            iconColor: BK.pink,
            title: 'Email Address',
            subtitle: user.email,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: BK.card,
              content: Text('Email changes require backend integration.',
                  style: TextStyle(color: BK.text)),
            )),
          ),

          _buildSection('Preferences'),
          _buildTile(
            icon: Icons.notifications,
            iconColor: BK.lol,
            title: 'Push Notifications',
            subtitle: 'Likes, comments & new followers',
            trailing: Switch(
              value: _notificationsEnabled,
              onChanged: (v) => setState(() => _notificationsEnabled = v),
              activeColor: BK.accent,
            ),
          ),
          _buildTile(
            icon: Icons.lock_outline,
            iconColor: BK.val,
            title: 'Private Account',
            subtitle: _privateAccount
                ? 'Only approved followers can see your posts'
                : 'Everyone can see your posts',
            trailing: Switch(
              value: _privateAccount,
              onChanged: (v) async {
                setState(() {
                  _privateAccount = v;
                });

                final currentUser = AppState.currentUser;
                if (currentUser != null) {
                  currentUser.isPrivate = v;
                  await AppState.updateUser(currentUser);

                  if (mounted) {
                    String message;
                    if (v) {
                      if (currentUser.pendingRequests.isNotEmpty) {
                        message = 'Account is now private. You have ${currentUser.pendingRequests.length} pending follow request(s) to review.';
                      } else {
                        message = 'Account is now private. Only approved followers can see your content.';
                      }
                    } else {
                      if (currentUser.pendingRequests.isNotEmpty) {
                        message = 'Account is now public. You still have ${currentUser.pendingRequests.length} pending follow request(s) waiting for your approval.';
                      } else {
                        message = 'Account is now public. Everyone can see your content.';
                      }
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: BK.card,
                        content: Text(
                          message,
                          style: TextStyle(color: BK.text),
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );

                    setState(() {});
                  }
                }
              },
              activeColor: BK.accent,
            ),
          ),
          _buildTile(
            icon: Icons.emoji_events,
            iconColor: BK.mc,
            title: 'Show on Leaderboard',
            subtitle: 'Let others see your rankings',
            trailing: Switch(
              value: _showOnLeaderboard,
              onChanged: (v) => setState(() => _showOnLeaderboard = v),
              activeColor: BK.accent,
            ),
          ),

          _buildSection('Appearance'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: BK.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: BK.border),
            ),
            child: const ThemeSwitcher(),
          ),

          _buildSection('Support'),
          _buildTile(
            icon: Icons.info,
            iconColor: BK.accent,
            title: 'About BLYNK',
            subtitle: 'Version 1.0.0',
            onTap: _showAbout,
          ),
          _buildTile(
            icon: Icons.privacy_tip,
            iconColor: BK.sub,
            title: 'Privacy Policy',
            subtitle: 'How we handle your data',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: BK.card,
              content: Text('Privacy Policy coming soon.',
                  style: TextStyle(color: BK.text)),
            )),
          ),
          _buildTile(
            icon: Icons.description,
            iconColor: BK.sub,
            title: 'Terms of Service',
            subtitle: 'Rules and guidelines',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: BK.card,
              content: Text('Terms of Service coming soon.',
                  style: TextStyle(color: BK.text)),
            )),
          ),

          _buildSection('Account Actions'),
          _buildTile(
            icon: Icons.logout,
            iconColor: BK.error,
            title: 'Log Out',
            subtitle: 'Sign out of your account',
            destructive: true,
            onTap: _confirmLogout,
          ),
          _buildTile(
            icon: Icons.switch_account,
            iconColor: BK.accent,
            title: 'Switch Account',
            subtitle: 'Jump to another registered account',
            onTap: _showSwitchAccount,
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}