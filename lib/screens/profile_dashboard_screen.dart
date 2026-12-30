import 'package:firebase_auth/firebase_auth.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../models/account_profile.dart';
import '../models/account_type.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';
import 'edit_profile_screen.dart';
import 'chats_screen.dart';
import 'jobs_screen.dart';
import 'notifications_screen.dart';
import 'welcome_screen.dart';

class ProfileDashboardScreen extends StatefulWidget {
  const ProfileDashboardScreen({this.accountType, super.key});

  final AccountType? accountType;

  @override
  State<ProfileDashboardScreen> createState() => _ProfileDashboardScreenState();
}

class _ProfileDashboardScreenState extends State<ProfileDashboardScreen> {
  final _profiles = ProfileService();
  final _auth = AuthService();
  final _notifications = NotificationService();

  AccountType? _accountType;
  AccountType _selectedAccountType = AccountType.client;
  AccountProfile? _profile;
  String? _error;
  bool _loading = true;
  bool _needsAccountType = false;
  bool _saving = false;
  bool _sendingVerification = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
      _needsAccountType = false;
    });
    try {
      final accountType =
          widget.accountType ?? await _profiles.accountTypeForCurrentUser();
      if (accountType == null) {
        if (!mounted) return;
        setState(() {
          _needsAccountType = true;
          _loading = false;
        });
        return;
      }
      final profile = await _profiles.loadOrCreateProfile(accountType);
      if (!mounted) return;
      setState(() {
        _accountType = accountType;
        _profile = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _profileErrorMessage(error);
        _loading = false;
      });
    }
  }

  String _profileErrorMessage(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        return 'Profile access was denied. Check that the owner-only Firestore rules are published.';
      }
      if (error.code == 'unavailable' ||
          error.code == 'failed-precondition' ||
          error.code == 'not-found') {
        return 'Cloud Firestore is not ready for this project yet. Enable Firestore for qamber-workspace, then try again.';
      }
      return 'We could not load your profile from Firestore. Please try again.';
    }
    return 'We could not load your profile. Please try again.';
  }

  Future<void> _chooseAccountType() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _profiles.loadOrCreateProfile(_selectedAccountType);
      if (!mounted) return;
      setState(() {
        _accountType = _selectedAccountType;
        _profile = profile;
        _needsAccountType = false;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _profileErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _editProfile() async {
    final profile = _profile;
    if (profile == null) return;
    final updatedProfile = await Navigator.of(context).push<AccountProfile>(
      MaterialPageRoute<AccountProfile>(
        builder: (_) => EditProfileScreen(profile: profile),
      ),
    );
    if (updatedProfile == null || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _profiles.saveProfile(updatedProfile);
      if (!mounted) return;
      setState(() => _profile = updatedProfile);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_profileErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendVerificationEmail() async {
    setState(() => _sendingVerification = true);
    try {
      await _profiles.sendVerificationEmail();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Verification email sent.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not send the verification email. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingVerification = false);
    }
  }

  Future<void> _checkVerification() async {
    try {
      await _profiles.refreshCurrentUser();
      await _loadProfile();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not refresh your account status.')),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final accountType = _accountType;

    return Scaffold(
      backgroundColor: AppTheme.page,
      appBar: AppBar(
        title: Text(
          accountType == AccountType.freelancer
              ? 'Freelancer dashboard'
              : accountType == AccountType.client
              ? 'Client dashboard'
              : 'Your profile',
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _errorContent()
            : _needsAccountType
            ? _accountTypeContent()
            : _dashboardContent(user),
      ),
    );
  }

  Widget _errorContent() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppTheme.blue, size: 42),
          const SizedBox(height: 16),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.navy, height: 1.45),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _accountTypeContent() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 24),
      const Text(
        'Choose your account type',
        style: TextStyle(
          color: AppTheme.navy,
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'This account has no saved profile type yet. Choose one to create its separate profile.',
        style: TextStyle(color: AppTheme.muted, height: 1.4),
      ),
      const SizedBox(height: 22),
      AccountTypeSelector(
        value: _selectedAccountType,
        onChanged: (value) => setState(() => _selectedAccountType = value),
      ),
      const SizedBox(height: 20),
      PrimaryAuthButton(
        label: 'Continue',
        isLoading: _loading,
        onPressed: _chooseAccountType,
      ),
    ],
  );

  Widget _dashboardContent(User? user) {
    final profile = _profile;
    if (profile == null) return const SizedBox.shrink();

    final portfolioOwner =
        user?.email?.trim().toLowerCase() == ProfileService.ownerEmail;
    final needsVerification =
        portfolioOwner &&
        profile.accountType == AccountType.freelancer &&
        user?.emailVerified == false;

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          if (needsVerification) ...[
            _verificationNotice(),
            const SizedBox(height: 14),
          ],
          _profileHeader(profile),
          const SizedBox(height: 15),
          _completionCard(profile),
          const SizedBox(height: 15),
          _QuickActions(
            profile: profile,
            saving: _saving,
            onEditProfile: _editProfile,
            onJobs: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => JobsScreen(accountType: profile.accountType),
              ),
            ),
            onChats: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const ChatsScreen()),
            ),
            onNotifications: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationsScreen(),
              ),
            ),
            notificationStream: _notifications.watchUnreadCount(),
          ),
          const SizedBox(height: 18),
          _detailsSection('Profile details', Icons.person_outline_rounded, [
            _detail('Name', profile.name),
            _detail('Professional title', profile.professionalTitle),
            _detail('Location', profile.location),
            _detail('Experience', profile.experience),
          ]),
          _detailsSection('Contact', Icons.contact_mail_outlined, [
            _detail('Email', profile.email),
            _detail('WhatsApp', profile.whatsapp),
          ]),
          _detailsSection('Education', Icons.school_outlined, [
            _detail('Current education', profile.education),
            _detail('University', profile.university),
            _detail('Previous education', profile.previousEducation),
          ]),
          _listSection('Skills', Icons.auto_awesome_outlined, profile.skills),
          _listSection(
            'Services',
            Icons.design_services_outlined,
            profile.services,
          ),
          _listSection(
            'Portfolio categories',
            Icons.folder_open_outlined,
            profile.portfolioCategories,
          ),
          const SizedBox(height: 8),
          Text(
            profile.accountType == AccountType.freelancer
                ? 'Your freelancer profile is private to your signed-in account.'
                : 'Your client profile is stored separately from freelancer profiles.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _verificationNotice() {
    final user = FirebaseAuth.instance.currentUser;
    final verified = user?.emailVerified ?? false;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.paleBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Verify your email to load your portfolio details',
            style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your supplied profile details are only added after this account verifies its email address.',
            style: TextStyle(color: AppTheme.muted, height: 1.35),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _sendingVerification ? null : _sendVerificationEmail,
                child: Text(
                  _sendingVerification
                      ? 'Sending...'
                      : 'Send verification email',
                ),
              ),
              TextButton(
                onPressed: _checkVerification,
                child: Text(
                  verified ? 'Refresh profile' : 'I verified my email',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileHeader(AccountProfile profile) {
    final initials = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, AppTheme.blue],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 31,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
            child: Text(
              initials.isEmpty ? profile.accountType.label[0] : initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name.isEmpty ? 'Your profile' : profile.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  profile.professionalTitle.isEmpty
                      ? profile.accountType.label
                      : profile.professionalTitle,
                  style: const TextStyle(color: Colors.white70),
                ),
                if (profile.location.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    profile.location,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _completionCard(AccountProfile profile) {
    final percent = profile.completionPercent;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile completion',
                  style: TextStyle(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: AppTheme.blue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          LinearProgressIndicator(
            value: percent / 100,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
            color: AppTheme.blue,
            backgroundColor: AppTheme.paleBlue,
          ),
          const SizedBox(height: 9),
          Text(
            percent == 100
                ? 'Your profile has all the key details.'
                : 'Add the missing details to make your profile more complete.',
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _detailsSection(String title, IconData icon, List<Widget> details) {
    final visibleDetails = details
        .where((detail) => detail is! SizedBox)
        .toList();
    if (visibleDetails.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title,
      icon,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: visibleDetails,
      ),
    );
  }

  Widget _detail(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(color: AppTheme.navy, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _listSection(String title, IconData icon, List<String> values) {
    if (values.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title,
      icon,
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: values
            .map(
              (value) => Chip(
                label: Text(value),
                backgroundColor: AppTheme.paleBlue,
                side: BorderSide.none,
                labelStyle: const TextStyle(color: AppTheme.navy),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _sectionCard(String title, IconData icon, Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 13),
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppTheme.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: AppTheme.blue),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.profile,
    required this.saving,
    required this.onEditProfile,
    required this.onJobs,
    required this.onChats,
    required this.onNotifications,
    required this.notificationStream,
  });

  final AccountProfile profile;
  final bool saving;
  final VoidCallback onEditProfile;
  final VoidCallback onJobs;
  final VoidCallback onChats;
  final VoidCallback onNotifications;
  final Stream<int> notificationStream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: notificationStream,
      builder: (context, snapshot) {
        final unread = snapshot.data ?? 0;
        final isClient = profile.accountType == AccountType.client;
        final items = [
          _ActionItem(
            icon: saving
                ? Icons.hourglass_top_rounded
                : Icons.edit_outlined,
            label: saving ? 'Saving...' : 'Edit profile',
            onTap: saving ? null : onEditProfile,
            filled: true,
          ),
          _ActionItem(
            icon: isClient ? Icons.post_add_rounded : Icons.search_rounded,
            label: isClient ? 'Manage jobs' : 'Browse jobs',
            onTap: onJobs,
          ),
          _ActionItem(
            icon: Icons.forum_outlined,
            label: 'Chats',
            onTap: onChats,
          ),
          _ActionItem(
            icon: Icons.notifications_outlined,
            label: 'Notifications',
            onTap: onNotifications,
            badgeCount: unread,
          ),
        ];

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.4,
          children: items,
        );
      },
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? AppTheme.blue : Colors.white;
    final fg = filled ? Colors.white : AppTheme.navy;
    final iconColor = filled ? Colors.white : AppTheme.blue;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: filled ? null : Border.all(color: AppTheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Badge(
                  isLabelVisible: badgeCount > 0,
                  label: Text('$badgeCount'),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
