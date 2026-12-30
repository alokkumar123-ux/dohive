import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../models/job_model.dart';
import '../models/work_interest.dart';
import '../providers/job_provider.dart';
import '../services/work_service.dart';
import '../utils/profile_gate.dart';
import 'motion.dart';

class WorkProgressPanel extends StatefulWidget {
  const WorkProgressPanel({
    super.key,
    required this.job,
    this.primaryActionOnly = false,
  });

  final JobModel job;
  final bool primaryActionOnly;

  @override
  State<WorkProgressPanel> createState() => _WorkProgressPanelState();
}

class _WorkProgressPanelState extends State<WorkProgressPanel> {
  bool _busy = false;
  bool _checkingProfile = false;

  Future<void> _expressInterest(JobProvider provider, JobModel job) async {
    if (_busy || _checkingProfile) return;
    _checkingProfile = true;
    try {
      final allowed = await ensureProfileCompleted(context);
      if (allowed && mounted) {
        await _run(() => provider.expressWorkInterest(job));
      }
    } finally {
      _checkingProfile = false;
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? confirmation,
    String confirmLabel = 'Confirm',
  }) async {
    if (_busy) return;
    if (confirmation != null) {
      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: Text(confirmation),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            HoldToConfirm(
              label: confirmLabel,
              onConfirmed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = error is WorkFlowException
          ? error.message
          : 'Couldn’t update the work. Check your connection and try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobProvider>();
    final job = widget.job;
    final isPoster = job.postedByUserId == provider.currentUser.id;
    final status = provider.workStatus(job.id);
    final interest = provider.myWorkInterest(job.id);
    if (widget.primaryActionOnly) {
      if (isPoster ||
          status != WorkStatus.open ||
          interest != null ||
          !job.isListingOpen) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          width: double.infinity,
          child: ProgressAction(
            busy: _busy,
            label: 'Express interest',
            color: DohiveTheme.primaryTeal,
            onPressed: () => _expressInterest(provider, job),
          ),
        ),
      );
    }
    final candidates = isPoster
        ? provider.workCandidates(job.id)
        : <WorkInterest>[];
    final selected = candidates
        .where((candidate) => candidate.selected)
        .firstOrNull;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DohiveTheme.mintSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Work status', style: DohiveTheme.headingSmall),
              ),
              if (_busy) const CupertinoActivityIndicator(),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            status == WorkStatus.open && !job.isListingOpen
                ? job.listingStatus.label
                : interest?.statusFor(status) ?? status.label,
            style: TextStyle(
              color: DohiveTheme.primaryTeal,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (provider.workDataUnavailable)
            const Text(
              'Work updates are unavailable. Reopen the app to reconnect.',
            ),
          if (isPoster && status == WorkStatus.open && job.isListingOpen) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Flexible(
                  child: Text(
                    'Interested workers',
                    style: DohiveTheme.headingSmall,
                  ),
                ),
                const SizedBox(width: 6),
                RollingNumber(
                  value: candidates.length,
                  style: DohiveTheme.headingSmall,
                ),
              ],
            ),
            if (candidates.isEmpty)
              const Text('No workers have expressed interest yet.'),
            for (final candidate in candidates)
              Row(
                children: [
                  Expanded(child: Text(candidate.workerName)),
                  CupertinoButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => provider.selectWorker(job, candidate),
                            confirmation:
                                'Select ${candidate.workerName} for this work?',
                            confirmLabel: 'Select worker',
                          ),
                    child: const Text('Select'),
                  ),
                ],
              ),
          ],
          if (isPoster && selected != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Selected worker: ${selected.workerName}'),
            ),
          if (isPoster && status == WorkStatus.assigned)
            CupertinoButton.filled(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => provider.completeWork(job),
                      confirmation: 'Mark this work completed?',
                      confirmLabel: 'Mark completed',
                    ),
              child: const Text('Mark completed'),
            ),
          if (!isPoster && status == WorkStatus.open && interest != null)
            const Text('Follow this work in Activity under My Work.'),
        ],
      ),
    );
  }
}
