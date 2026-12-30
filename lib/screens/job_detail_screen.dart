import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/theme.dart';
import '../models/job_model.dart';
import '../models/work_interest.dart';
import '../providers/job_provider.dart';
import '../utils/call_helper.dart';
import '../utils/profile_gate.dart';
import '../widgets/work_progress_panel.dart';
import '../widgets/company_logo.dart';
import '../widgets/motion.dart';
import 'chat_detail_screen.dart';

class JobDetailScreen extends StatefulWidget {
  final JobModel job;
  final bool preview;
  final String? heroTag;

  const JobDetailScreen({
    super.key,
    required this.job,
    this.preview = false,
    this.heroTag,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  bool _isPlayingVoice = false;

  Future<void> _handleGovtRedirect(JobModel job) async {
    if (!job.isListingOpen) return;
    HapticFeedback.heavyImpact();
    final rawUrl = job.applyUrl ?? 'https://www.india.gov.in';
    final uri = Uri.tryParse(rawUrl);

    bool launched = false;
    if (uri != null) {
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        launched = false;
      }
    }

    if (!mounted) return;

    if (!launched) {
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Official Govt. Portal'),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              'You are being redirected to the official government portal:\n\n$rawUrl',
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: rawUrl));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Official portal link copied: $rawUrl'),
                    backgroundColor: DohiveTheme.primaryTeal,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Copy Link'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _openInAppChat(JobModel job) async {
    final allowed = await ensureProfileCompleted(context);
    if (!allowed || !mounted) return;
    HapticFeedback.mediumImpact();
    final provider = Provider.of<JobProvider>(context, listen: false);
    final thread = await provider.startOrOpenChat(job);
    if (!mounted) return;
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => ChatDetailScreen(thread: thread)),
    );
  }

  Future<void> _callPoster(JobModel job) async {
    final allowed = await ensureProfileCompleted(context);
    if (!allowed || !mounted) return;
    callPosterDirectly(
      context,
      posterName: job.company,
      phoneNumber: job.posterPhone,
    );
  }

  Future<void> _confirmDelete(JobModel job, JobProvider provider) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete this post?'),
        content: const Text(
          'This permanently removes your listing from DoHive.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          HoldToConfirm(
            label: 'Delete',
            onConfirmed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await provider.deleteJob(job.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t delete this listing.')),
      );
    }
  }

  void _shareJob() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Job link copied to clipboard: dohive.app/jobs/${widget.job.id}',
        ),
        backgroundColor: DohiveTheme.primaryTeal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    final job = widget.preview
        ? widget.job
        : provider.findJobById(widget.job.id) ?? widget.job;
    final isSaved = job.isSaved;
    final isPoster = job.postedByUserId == provider.currentUser.id;
    final workStatus = provider.workStatus(job.id);

    return Scaffold(
      backgroundColor: DohiveTheme.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back button
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.chevron_left,
                        color: Color(0xFF0F172A),
                        size: 22,
                      ),
                    ),
                  ),

                  if (widget.preview)
                    const Text('Listing Preview')
                  else
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            provider.toggleSave(job.id);
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            child: Icon(
                              isSaved
                                  ? CupertinoIcons.heart_fill
                                  : CupertinoIcons.heart,
                              color: isSaved
                                  ? DohiveTheme.coral
                                  : const Color(0xFF0F172A),
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _shareJob,
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            child: const Icon(
                              CupertinoIcons.share,
                              color: Color(0xFF0F172A),
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // Scrollable Job Details
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // Company Card Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.heroTag != null &&
                            !MediaQuery.disableAnimationsOf(context))
                          Hero(
                            tag: widget.heroTag!,
                            child: CompanyLogo(
                              company: job.company,
                              isGovt: job.isGovt,
                              size: 52,
                            ),
                          )
                        else
                          CompanyLogo(
                            company: job.company,
                            isGovt: job.isGovt,
                            size: 52,
                          ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      job.company,
                                      style: DohiveTheme.headingSmall.copyWith(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  if (job.isVerified) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      CupertinoIcons.checkmark_seal_fill,
                                      color: Color(0xFF0284C7),
                                      size: 16,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                job.companyCategory,
                                style: DohiveTheme.caption.copyWith(
                                  color: DohiveTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.location_solid,
                                    size: 12,
                                    color: Color(0xFFEF4444),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      job.location,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: DohiveTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Title & Pay
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.title,
                                style: DohiveTheme.headingLarge.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                job.company,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: DohiveTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              job.salary,
                              style: DohiveTheme.headingLarge.copyWith(
                                color: DohiveTheme.primaryTeal,
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                              ),
                            ),
                            Text(
                              job.salaryPeriod,
                              style: TextStyle(
                                fontSize: 12,
                                color: DohiveTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Badges (Category, Employment Type, Work Type)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildTagPill(
                          CupertinoIcons.briefcase,
                          job.isGovt ? 'Govt. Job (Admin)' : job.category,
                        ),
                        _buildTagPill(CupertinoIcons.clock, job.employmentType),
                        _buildTagPill(
                          CupertinoIcons.building_2_fill,
                          job.workType,
                        ),
                        if (job.scheduledDateTime != null)
                          _buildTagPill(
                            CupertinoIcons.calendar,
                            job.scheduledDateTime!,
                          ),
                      ],
                    ),

                    if (job.isWorkPost) ...[
                      const SizedBox(height: 16),
                      WorkProgressPanel(job: job),
                    ],
                    if (job.isGovt) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF4FB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              CupertinoIcons.shield_lefthalf_fill,
                              color: Color(0xFF0369A1),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Verified Government Opening posted by Dohive Admin. Tapping Apply redirects you to the official application link.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF0C4A6E),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Voice Description Player (for Work posts)
                    if (job.hasVoiceNote) ...[
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _isPlayingVoice = !_isPlayingVoice);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: DohiveTheme.mintSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: DohiveTheme.mintBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _isPlayingVoice
                                    ? CupertinoIcons.pause_circle_fill
                                    : CupertinoIcons.play_circle_fill,
                                color: DohiveTheme.primaryTeal,
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Voice Task Description',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: DohiveTheme.primaryTealDark,
                                      ),
                                    ),
                                    Text(
                                      _isPlayingVoice
                                          ? 'Playing voice brief...'
                                          : 'Tap to listen (${job.voiceDuration ?? '0:15'})',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: DohiveTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                CupertinoIcons.waveform,
                                color: DohiveTheme.primaryTeal,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Uploaded Task Images (for Work posts)
                    if (job.attachmentImages.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Task Photos',
                        style: DohiveTheme.headingSmall.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 96,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: job.attachmentImages.length,
                          itemBuilder: (context, idx) {
                            final imgPath = job.attachmentImages[idx];
                            final isNetwork = imgPath.startsWith('http');
                            return Container(
                              width: 112,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: DohiveTheme.borderSubtle,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: isNetwork || kIsWeb
                                    ? CachedNetworkImage(
                                        imageUrl: imgPath,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) => Container(
                                          color: const Color(0xFFF1F5F9),
                                          child:
                                              const CupertinoActivityIndicator(),
                                        ),
                                        errorWidget: (context, url, error) =>
                                            Container(
                                              color: const Color(0xFFF1F5F9),
                                              child: const Icon(
                                                CupertinoIcons.photo,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                      )
                                    : Image.file(
                                        File(imgPath),
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Job Overview
                    Text(
                      'Job Overview',
                      style: DohiveTheme.headingSmall.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      job.overview,
                      style: DohiveTheme.bodyRegular.copyWith(
                        color: const Color(0xFF334155),
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 2x2 Specs Grid
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildSpecItem(
                                  icon: CupertinoIcons.briefcase,
                                  title: 'Experience',
                                  value: job.experience,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 45,
                                color: const Color(0xFFE2E8F0),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _buildSpecItem(
                                  icon: CupertinoIcons.device_laptop,
                                  title: 'Qualification',
                                  value: job.qualification,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24, color: Color(0xFFE2E8F0)),
                          Row(
                            children: [
                              Expanded(
                                child: _buildSpecItem(
                                  icon: CupertinoIcons.location,
                                  title: 'Location',
                                  value: job.location,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 45,
                                color: const Color(0xFFE2E8F0),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _buildSpecItem(
                                  icon: CupertinoIcons.person_2,
                                  title: 'No. of Openings',
                                  value: '${job.openings}',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Key Responsibilities
                    Text(
                      'Key Responsibilities',
                      style: DohiveTheme.headingSmall.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...job.responsibilities.map(
                      (resp) => Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 6, right: 10),
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0F172A),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                resp,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF334155),
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Perks & Benefits
                    Text(
                      'Perks & Benefits',
                      style: DohiveTheme.headingSmall.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPerkItem(
                          icon: CupertinoIcons.heart_circle,
                          label: 'Health\nInsurance',
                        ),
                        _buildPerkItem(
                          icon: CupertinoIcons.car_detailed,
                          label: 'Travel\nAllowance',
                        ),
                        _buildPerkItem(
                          icon: CupertinoIcons.rosette,
                          label: 'Performance\nIncentives',
                        ),
                        _buildPerkItem(
                          icon: CupertinoIcons.chart_bar_alt_fill,
                          label: 'Growth\nOpportunities',
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),

            if (!isPoster || !job.isWorkPost || workStatus == WorkStatus.open)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: DohiveTheme.borderSubtle),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (job.isGovt) ...[
                        FilledButton.icon(
                          icon: const Icon(Icons.open_in_new),
                          onPressed: job.isListingOpen && !widget.preview
                              ? () => _handleGovtRedirect(job)
                              : null,
                          label: Text(
                            job.isListingOpen
                                ? 'Apply on Official Link'
                                : job.listingStatus.label,
                          ),
                        ),
                        if (job.isListingOpen && job.governmentDeadline != null)
                          Text(
                            'Closes on ${job.deadline}',
                            textAlign: TextAlign.center,
                          ),
                      ] else if (isPoster)
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _confirmDelete(job, provider),
                          label: const Text('Delete My Post'),
                        )
                      else ...[
                        if (job.isWorkPost)
                          WorkProgressPanel(job: job, primaryActionOnly: true),
                        if (job.isListingOpen ||
                            provider.myWorkInterest(job.id)?.selected == true)
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openInAppChat(job),
                                  icon: const Icon(Icons.chat_bubble_outline),
                                  label: const Text('Chat'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _callPoster(job),
                                  icon: const Icon(Icons.call_outlined),
                                  label: const Text('Call Poster'),
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            job.listingStatus.label,
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF475569)),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: DohiveTheme.primaryTeal),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  color: DohiveTheme.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildPerkItem({required IconData icon, required String label}) {
    return SizedBox(
      width: 76,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: DohiveTheme.mintSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DohiveTheme.mintBorder, width: 1),
            ),
            child: Icon(icon, color: DohiveTheme.primaryTeal, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
