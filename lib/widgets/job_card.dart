import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show InkWell, Material, TextButton;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../models/job_model.dart';
import '../providers/job_provider.dart';
import '../screens/job_detail_screen.dart';
import 'company_logo.dart';
import 'motion.dart';

class JobCard extends StatelessWidget {
  final JobModel job;
  final String? statusLabel;
  final String? reviewLabel;
  final bool compact;

  const JobCard({
    super.key,
    required this.job,
    this.statusLabel,
    this.reviewLabel,
    this.compact = false,
  });

  void _openListing(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) =>
            JobDetailScreen(job: job, heroTag: 'job-logo-${job.id}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => VelocityTilt(
    child: compact ? _buildCompact(context) : _buildFull(context),
  );

  Widget _companyLogo(BuildContext context, double size) => HeroMode(
    enabled: !MediaQuery.disableAnimationsOf(context),
    child: Hero(
      tag: 'job-logo-${job.id}',
      child: CompanyLogo(company: job.company, isGovt: job.isGovt, size: size),
    ),
  );

  Widget _buildFull(BuildContext context) {
    final distanceKm = Provider.of<JobProvider>(
      context,
      listen: false,
    ).distanceToJobKm(job);
    final String? scopeBadge = job.isVisibleNationwide
        ? 'Nationwide'
        : (distanceKm != null
              ? '${distanceKm.toStringAsFixed(1)} km away'
              : (job.visibilityRadiusKm != null
                    ? 'Within ${job.visibilityRadiusKm!.round()} km'
                    : null));

    return GestureDetector(
      onTap: () => _openListing(context),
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
            if (statusLabel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  statusLabel!,
                  style: TextStyle(
                    color: DohiveTheme.primaryTeal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _companyLogo(context, 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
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
                        job.company,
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
                              job.location,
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
                      job.salary,
                      style: DohiveTheme.headingSmall.copyWith(
                        color: DohiveTheme.primaryTeal,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      job.salaryPeriod,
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
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: job.tags.map((tag) {
                      final isSpecial =
                          tag.contains('Govt') || tag.contains('Open');
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isSpecial
                              ? const Color(0xFFEAF4FB)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isSpecial
                                ? const Color(0xFF0E608B)
                                : const Color(0xFF475569),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (scopeBadge != null)
                      Text(
                        scopeBadge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: DohiveTheme.primaryTeal,
                        ),
                      ),
                    Text(
                      job.postedAgo,
                      style: TextStyle(
                        fontSize: 12,
                        color: DohiveTheme.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (reviewLabel != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _openListing(context),
                  child: Text(reviewLabel!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    const muted = Color(0xFF5D6867);
    const teal = Color(0xFF075B53);
    final tags = job.tags.take(3);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0900241E),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: CupertinoColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFF2F5F3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openListing(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _companyLogo(context, 34),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  job.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF192523),
                                  ),
                                ),
                                if (job.company.isNotEmpty)
                                  Text(
                                    job.company,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (job.salary.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              flex: 0,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 95),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      job.salary,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: teal,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      job.salaryPeriod,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (job.location.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              CupertinoIcons.location,
                              size: 11,
                              color: muted,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                job.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (tags.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            for (final tag in tags)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE7F5EF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    tag,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF1C675B),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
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
