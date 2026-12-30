import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../screens/profile_setup_screen.dart';

/// Prompts for a completed profile before starting a work action.
Future<bool> ensureProfileCompleted(BuildContext context) async {
  final provider = Provider.of<JobProvider>(context, listen: false);
  if (provider.currentUser.isProfileComplete) {
    return true;
  }

  HapticFeedback.mediumImpact();
  final shouldCreate = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: DohiveTheme.mintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.person_crop_circle_badge_checkmark,
                color: DohiveTheme.primaryTeal,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Complete Your Profile First',
              style: DohiveTheme.headingMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Complete your profile with your address and Aadhaar details to post work, express interest, or contact a poster.',
              textAlign: TextAlign.center,
              style: DohiveTheme.bodyRegular.copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: CupertinoButton(
                color: DohiveTheme.coral,
                borderRadius: BorderRadius.circular(16),
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Create Profile & KYC',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Not Now',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: DohiveTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (shouldCreate != true || !context.mounted) return false;

  final completed = await Navigator.push<bool>(
    context,
    CupertinoPageRoute(
      fullscreenDialog: true,
      builder: (_) => const ProfileSetupScreen(),
    ),
  );

  return completed == true || provider.currentUser.isProfileComplete;
}
