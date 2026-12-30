import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/user_model.dart';
import '../providers/job_provider.dart';
import 'admin_panel_screen.dart';
import 'chats_screen.dart';
import 'earnings_screen.dart';
import 'govt_alert_settings_screen.dart';
import 'profile_setup_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _openProfileSetup(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => const ProfileSetupScreen(),
      ),
    );
  }

  void _showSettings(BuildContext context, UserModel user) {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Account Settings'),
        message: Text(
          user.mobileNumber.isNotEmpty
              ? '${user.name} • ${user.mobileNumber}'
              : user.name,
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _openProfileSetup(context);
            },
            child: const Text('Edit Profile & Aadhaar KYC'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                CupertinoPageRoute(builder: (_) => const GovtAlertSettingsScreen()),
              );
            },
            child: const Text('Government Exam Updates'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              Provider.of<JobProvider>(context, listen: false).loadRemoteData();
            },
            child: const Text('Refresh from Firebase'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              await Provider.of<JobProvider>(context, listen: false).signOut();
            },
            child: const Text('Log Out'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _showHelpSupport(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Dohive Support'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Need assistance with your work postings, applications, or Aadhaar verification?\n\nEmail: support@dohive.app',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showSavedJobs(BuildContext context) {
    final provider = Provider.of<JobProvider>(context, listen: false);
    final saved = provider.savedJobs;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.7,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Saved Jobs (${saved.length})', style: DohiveTheme.headingMedium),
            const SizedBox(height: 14),
            if (saved.isEmpty)
              const Expanded(
                child: Center(
                  child: Text(
                    'No saved jobs yet.\nTap the heart icon on any job to save it here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), height: 1.5),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: saved.length,
                  itemBuilder: (context, index) {
                    final j = saved[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: DohiveTheme.mintBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          j.company.isNotEmpty ? j.company[0] : 'D',
                          style: TextStyle(
                            color: DohiveTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(j.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${j.company} • ${j.salary}'),
                      trailing: const Icon(CupertinoIcons.chevron_forward, size: 16),
                      onTap: () => Navigator.pop(ctx),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildKycBanner(BuildContext context, UserModel user) {
    final status = user.kycStatus;
    late final Color bg;
    late final Color border;
    late final Color textColor;
    late final IconData icon;
    late final String title;
    late final String subtitle;

    if (!user.isProfileComplete || status == 'not_submitted') {
      bg = DohiveTheme.coralSoft;
      border = DohiveTheme.coral.withValues(alpha: 0.35);
      textColor = DohiveTheme.coral;
      icon = CupertinoIcons.person_crop_circle_badge_exclam;
      title = 'Complete Your Profile & Aadhaar KYC';
      subtitle = 'Complete your profile to post, express interest, or contact a poster';
    } else if (status == 'verified') {
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFFA7F3D0);
      textColor = const Color(0xFF065F46);
      icon = CupertinoIcons.checkmark_seal_fill;
      title = 'Aadhaar Verified by Admin';
      subtitle = 'Your identity is verified on Dohive';
    } else if (status == 'rejected') {
      bg = const Color(0xFFFEF2F2);
      border = const Color(0xFFFECACA);
      textColor = const Color(0xFFB91C1C);
      icon = CupertinoIcons.xmark_shield_fill;
      title = 'Verification Needs Update';
      subtitle = user.kycNote.isEmpty
          ? 'Tap to update and resubmit your verification details.'
          : user.kycNote;
    } else {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      textColor = const Color(0xFF92400E);
      icon = CupertinoIcons.clock_fill;
      title = 'Pending Admin Verification';
      subtitle = 'Profile saved • Admin will verify your Aadhaar from Admin Panel';
    }

    return GestureDetector(
      onTap: () => _openProfileSetup(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Icon(icon, color: textColor, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: textColor.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_forward, color: textColor, size: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    final user = provider.currentUser;
    final initials = user.name
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // Settings Gear top right
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showSettings(context, user);
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: DohiveTheme.borderSubtle),
                    ),
                    child: const Icon(
                      CupertinoIcons.gear,
                      color: Color(0xFF0F172A),
                      size: 22,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Profile Avatar & Name Section
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => _openProfileSetup(context),
                    child: Stack(
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: DohiveTheme.primaryTeal,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initials.isEmpty ? 'D' : initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 26,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: DohiveTheme.primaryTeal,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              CupertinoIcons.pencil,
                              color: Colors.white,
                              size: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: DohiveTheme.headingLarge.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (user.mobileNumber.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            user.mobileNumber,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: DohiveTheme.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        if (user.isOpenToOpportunities)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFA7F3D0)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  CupertinoIcons.circle_fill,
                                  size: 8,
                                  color: Color(0xFF10B981),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Open to opportunities',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF065F46),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // KYC / Profile Status Banner
              _buildKycBanner(context, user),

              if (provider.isAdmin) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (_) => const AdminPanelScreen(),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0C5A52), Color(0xFF147D72)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: DohiveTheme.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            CupertinoIcons.shield_lefthalf_fill,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Admin Panel',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Verify Aadhaar KYC, publish Govt. Jobs & manage posts',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          CupertinoIcons.chevron_forward,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Rating and Location Row
              Row(
                children: [
                  Row(
                    children: [
                      const Icon(CupertinoIcons.star_fill, size: 16, color: DohiveTheme.starGold),
                      const SizedBox(width: 5),
                      Text(
                        '${user.rating} (${user.reviewsCount} reviews)',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.location_solid, size: 16, color: Color(0xFFEF4444)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            user.location,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: DohiveTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Text(
                user.bio,
                style: DohiveTheme.bodyRegular.copyWith(
                  color: const Color(0xFF475569),
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: CupertinoIcons.checkmark_shield_fill,
                      iconColor: const Color(0xFF0D9488),
                      count: '${user.completedTasks}',
                      label: 'Completed Tasks',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: CupertinoIcons.star_fill,
                      iconColor: DohiveTheme.starGold,
                      count: '${user.averageRating}',
                      label: 'Average Rating',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: CupertinoIcons.person_2_fill,
                      iconColor: const Color(0xFF2563EB),
                      count: '${user.happyClients}',
                      label: 'Happy Clients',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Apple Inset Grouped Menu List
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: DohiveTheme.borderSubtle),
                    boxShadow: DohiveTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      _buildMenuItem(
                        icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                        title: 'Profile & Aadhaar KYC',
                        trailingBadge: user.isProfileComplete ? user.kycStatus : 'Incomplete',
                        onTap: () => _openProfileSetup(context),
                      ),
                      const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                      _buildMenuItem(
                        icon: CupertinoIcons.chat_bubble_2,
                        title: 'Chats',
                        trailingBadge: '${provider.chatThreads.length} active',
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.push(
                            context,
                            CupertinoPageRoute(
                              builder: (context) => const ChatsScreen(),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                      _buildMenuItem(
                        icon: CupertinoIcons.heart,
                        title: 'Saved Jobs',
                        trailingBadge: '${provider.savedJobs.length}',
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _showSavedJobs(context);
                        },
                      ),
                      const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                      _buildMenuItem(
                        icon: CupertinoIcons.creditcard,
                        title: 'Payment & Earnings',
                        trailingBadge: '₹${user.walletBalance.toStringAsFixed(0)}',
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.push(
                            context,
                            CupertinoPageRoute(
                              builder: (context) => const EarningsScreen(),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                      _buildMenuItem(
                        icon: CupertinoIcons.gear,
                        title: 'Settings',
                        onTap: () => _showSettings(context, user),
                      ),
                      const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                      _buildMenuItem(
                        icon: CupertinoIcons.question_circle,
                        title: 'Help & Support',
                        onTap: () => _showHelpSupport(context),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: DohiveTheme.cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          Text(
            count,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: DohiveTheme.textSecondary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? trailingBadge,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF334155), size: 19),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingBadge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: DohiveTheme.mintBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                trailingBadge,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: DohiveTheme.primaryTeal,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          const Icon(
            CupertinoIcons.chevron_forward,
            color: Color(0xFF94A3B8),
            size: 16,
          ),
        ],
      ),
    );
  }
}
