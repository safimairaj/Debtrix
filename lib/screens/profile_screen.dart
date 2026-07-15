// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'login.dart';

class ProfileScreen extends StatelessWidget {
  final UserModel user;
  const ProfileScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final cardBg = isDark ? AppTheme.bgCard : AppTheme.bgCardWhite;
    final border = isDark ? AppTheme.divider : AppTheme.dividerLight;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profile',
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Sora')),
              const SizedBox(height: 24),

              // Profile card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                        color: AppTheme.primary.withOpacity(0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 10))
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Center(
                        child: Text(user.initials,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Sora')),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Sora')),
                          const SizedBox(height: 4),
                          Text(user.email,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontFamily: 'Sora')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              Text('Settings',
                  style: TextStyle(
                      color: textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Sora',
                      letterSpacing: 1)),
              const SizedBox(height: 12),

              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      iconColor: const Color(0xFF9B59B6),
                      iconBg: const Color(0xFF9B59B6).withOpacity(0.12),
                      title: 'Dark Mode',
                      textColor: textPrimary,
                      trailing: Switch.adaptive(
                        value: themeProvider.isDark,
                        onChanged: (_) => themeProvider.toggleTheme(),
                        activeColor: AppTheme.primary,
                      ),
                    ),
                    Divider(height: 1, color: border),
                    _SettingsTile(
                      icon: Icons.notifications_rounded,
                      iconColor: AppTheme.warning,
                      iconBg: AppTheme.warning.withOpacity(0.12),
                      title: 'Notifications',
                      textColor: textPrimary,
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                      onTap: () => _showNotificationsDialog(context, isDark, cardBg, textPrimary, textSecondary),
                    ),
                    Divider(height: 1, color: border),
                    _SettingsTile(
                      icon: Icons.security_rounded,
                      iconColor: AppTheme.secondary,
                      iconBg: AppTheme.secondary.withOpacity(0.12),
                      title: 'Privacy & Security',
                      textColor: textPrimary,
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                      onTap: () => _showPrivacyDialog(context, isDark, cardBg, textPrimary, textSecondary),
                    ),
                    Divider(height: 1, color: border),
                    _SettingsTile(
                      icon: Icons.help_rounded,
                      iconColor: AppTheme.primary,
                      iconBg: AppTheme.primary.withOpacity(0.12),
                      title: 'Help & Support',
                      textColor: textPrimary,
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                      onTap: () => _showHelpDialog(context, isDark, cardBg, textPrimary, textSecondary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: _SettingsTile(
                  icon: Icons.info_rounded,
                  iconColor: AppTheme.textMuted,
                  iconBg: AppTheme.textMuted.withOpacity(0.1),
                  title: 'About Debtrix',
                  textColor: textPrimary,
                  trailing: const Text('v1.0.0',
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontFamily: 'Sora')),
                  onTap: () => _showAboutDialog(context, isDark, cardBg, textPrimary, textSecondary),
                ),
              ),

              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
                ),
                child: _SettingsTile(
                  icon: Icons.logout_rounded,
                  iconColor: AppTheme.danger,
                  iconBg: AppTheme.danger.withOpacity(0.1),
                  title: 'Sign Out',
                  textColor: AppTheme.danger,
                  onTap: () => _confirmSignOut(context),
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 10),
                    const Text('Debtrix',
                        style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Sora')),
                    const SizedBox(height: 4),
                    Text('Smart expense splitting',
                        style: TextStyle(color: textSecondary, fontSize: 12, fontFamily: 'Sora')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotificationsDialog(BuildContext context, bool isDark, Color cardBg,
      Color textPrimary, Color textSecondary) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetHandle(),
            const SizedBox(height: 20),
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppTheme.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.notifications_rounded,
                    color: AppTheme.warning, size: 22),
              ),
              const SizedBox(width: 12),
              Text('Notifications',
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Sora')),
            ]),
            const SizedBox(height: 20),
            _NotifRow(label: 'New expense added', textColor: textPrimary),
            _NotifRow(label: 'Payment reminders', textColor: textPrimary),
            _NotifRow(label: 'Group settled', textColor: textPrimary),
            _NotifRow(label: 'Someone joined your group', textColor: textPrimary),
            const SizedBox(height: 16),
            Text('Note: Push notifications require mobile app.',
                style: TextStyle(
                    color: textSecondary, fontSize: 12, fontFamily: 'Sora')),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context, bool isDark, Color cardBg,
      Color textPrimary, Color textSecondary) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHandle(),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: AppTheme.secondary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.security_rounded,
                      color: AppTheme.secondary, size: 22),
                ),
                const SizedBox(width: 12),
                Text('Privacy & Security',
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Sora')),
              ]),
              const SizedBox(height: 20),
              _InfoItem(
                icon: Icons.lock_rounded,
                title: 'Data Encryption',
                desc: 'All your data is encrypted and stored securely on Firebase.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _InfoItem(
                icon: Icons.cloud_done_rounded,
                title: 'Cloud Storage',
                desc: 'Your expenses are backed up automatically to Firebase Firestore.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _InfoItem(
                icon: Icons.no_accounts_rounded,
                title: 'No Data Selling',
                desc: 'We never sell your personal data to third parties.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _InfoItem(
                icon: Icons.delete_forever_rounded,
                title: 'Delete Account',
                desc: 'You can delete your account and all data at any time.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpDialog(BuildContext context, bool isDark, Color cardBg,
      Color textPrimary, Color textSecondary) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHandle(),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.help_rounded,
                      color: AppTheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Text('Help & Support',
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Sora')),
              ]),
              const SizedBox(height: 20),
              _FaqItem(
                q: 'How do I create a group?',
                a: 'Tap the "New Group" button on the home screen or Groups tab. Enter a name, pick a category, and add members by their email.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _FaqItem(
                q: 'How does the debt simplification work?',
                a: 'Debtrix uses a greedy net-balance algorithm that minimizes the number of transactions needed to settle all debts in a group.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _FaqItem(
                q: 'How do I pay via UPI?',
                a: 'Go to a group → Settle Up → View Full Settlement Report → tap "Pay via UPI" on any payment you owe.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _FaqItem(
                q: 'Can I use this offline?',
                a: 'Yes! Debtrix uses a local SQLite database on mobile. Changes sync automatically when you are back online.',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _FaqItem(
                q: 'How do I delete a group?',
                a: 'Tap the ⋮ three-dot menu on any group card and select "Delete Group".',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context, bool isDark, Color cardBg,
      Color textPrimary, Color textSecondary) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.account_balance_wallet_rounded,
                  color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Debtrix',
                style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Sora')),
            const SizedBox(height: 4),
            Text('Version 1.0.0',
                style: TextStyle(
                    color: textSecondary, fontSize: 13, fontFamily: 'Sora')),
            const SizedBox(height: 16),
            Text(
              'Debtrix is a smart expense splitting app that uses an advanced debt simplification algorithm to minimize transactions between group members.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: textSecondary, fontSize: 13, fontFamily: 'Sora', height: 1.5),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _AboutRow(label: 'Built with', value: 'Flutter + Firebase', textPrimary: textPrimary),
                  _AboutRow(label: 'Algorithm', value: 'Greedy Net-Balance', textPrimary: textPrimary),
                  _AboutRow(label: 'Local DB', value: 'SQLite', textPrimary: textPrimary),
                  _AboutRow(label: 'Auth', value: 'Firebase Auth', textPrimary: textPrimary),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: 'Debtrix v1.0.0'));
              Navigator.pop(ctx);
              showSnackBar(context, 'Version info copied!');
            },
            child: const Text('Copy Info',
                style: TextStyle(color: AppTheme.textMuted, fontFamily: 'Sora')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
            child: const Text('Close', style: TextStyle(fontFamily: 'Sora')),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppTheme.bgCard : AppTheme.bgCardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out',
            style: TextStyle(
                color: AppTheme.danger,
                fontFamily: 'Sora',
                fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to sign out?',
            style: TextStyle(
                color: isDark
                    ? AppTheme.textSecondary
                    : AppTheme.textSecondaryLight,
                fontFamily: 'Sora')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false);
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
            color: AppTheme.divider, borderRadius: BorderRadius.circular(2)),
      ),
    );
  }
}

class _NotifRow extends StatefulWidget {
  final String label;
  final Color textColor;
  const _NotifRow({required this.label, required this.textColor});

  @override
  State<_NotifRow> createState() => _NotifRowState();
}

class _NotifRowState extends State<_NotifRow> {
  bool _enabled = true;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.label,
              style: TextStyle(
                  color: widget.textColor,
                  fontSize: 14,
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w500)),
          Switch.adaptive(
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
            activeColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final Color textPrimary;
  final Color textSecondary;

  const _InfoItem({
    required this.icon,
    required this.title,
    required this.desc,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Sora')),
                const SizedBox(height: 3),
                Text(desc,
                    style: TextStyle(
                        color: textSecondary, fontSize: 12, fontFamily: 'Sora', height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatefulWidget {
  final String q;
  final String a;
  final Color textPrimary;
  final Color textSecondary;

  const _FaqItem({
    required this.q,
    required this.a,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.primary.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(widget.q,
                      style: TextStyle(
                          color: widget.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora')),
                ),
                Icon(
                  _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 8),
              Text(widget.a,
                  style: TextStyle(
                      color: widget.textSecondary,
                      fontSize: 12,
                      fontFamily: 'Sora',
                      height: 1.5)),
            ],
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textPrimary;

  const _AboutRow(
      {required this.label, required this.value, required this.textPrimary});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontFamily: 'Sora')),
          Text(value,
              style: TextStyle(
                  color: textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Sora')),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final Color textColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.textColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: iconBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              color: textColor,
              fontFamily: 'Sora',
              fontWeight: FontWeight.w600,
              fontSize: 14)),
      trailing: trailing,
    );
  }
}