import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../constants/theme.dart';
import '../models/application_model.dart';
import 'company_logo.dart';

/// Card displaying a user's submitted application with status badge and timestamp.
class ApplicationCard extends StatelessWidget {
  final ApplicationModel application;
  final VoidCallback? onTap;

  const ApplicationCard({
    super.key,
    required this.application,
    this.onTap,
  });

  ({Color bg, Color text}) _statusColors(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('interview')) {
      return (
        bg: const Color(0xFFFCF0DF),
        text: const Color(0xFF8A4B08),
      );
    }
    if (lower.contains('accept') || lower.contains('complete')) {
      return (
        bg: const Color(0xFFE6F8F2),
        text: const Color(0xFF065F46),
      );
    }
    // Default: "Under review"
    return (
      bg: const Color(0xFFEAF4FB),
      text: const Color(0xFF0E608B),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badge = _statusColors(application.status);
    final appliedText = application.appliedDate.toLowerCase().startsWith('applied')
        ? application.appliedDate
        : 'Applied ${application.appliedDate}';

    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap!();
            },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DohiveTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: DohiveTheme.borderSubtle.withValues(alpha: 0.75),
            width: 1,
          ),
          boxShadow: DohiveTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompanyLogo(company: application.company, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.jobTitle,
                        style: DohiveTheme.headingSmall.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        application.company,
                        style: DohiveTheme.caption.copyWith(
                          color: DohiveTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.location,
                            size: 13,
                            color: DohiveTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              application.location,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DohiveTheme.textSecondary,
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      application.salary,
                      style: DohiveTheme.headingSmall.copyWith(
                        color: DohiveTheme.primaryTeal,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      application.salaryPeriod,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DohiveTheme.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: badge.bg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    application.status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: badge.text,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                Text(
                  appliedText,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DohiveTheme.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            if (application.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Note: "${application.note}"',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: DohiveTheme.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
