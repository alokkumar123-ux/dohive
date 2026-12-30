import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../models/work_interest.dart';
import '../providers/job_provider.dart';
import '../utils/call_helper.dart';
import '../utils/profile_gate.dart';
import '../widgets/chat_thread_card.dart';
import '../widgets/job_card.dart';
import '../widgets/motion.dart';
import '../widgets/page_chrome.dart';
import 'chat_detail_screen.dart';
import 'post_job_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobProvider>();
    final counts = [provider.chatThreads.length, provider.myPostedJobs.length, provider.myWorkInterests.length];
    final titles = ['Messages', 'Your posted work', 'Your work activity'];
    return Scaffold(
      backgroundColor: Colors.white,
      body: DohivePageSurface(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: DohivePageHeading(title: 'Chats & Activity', subtitle: 'Stay connected and track your work.'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SizedBox(width: double.infinity, child: CupertinoSlidingSegmentedControl<int>(
              backgroundColor: DohiveTheme.mintBackground,
              thumbColor: Colors.white,
              groupValue: _tabIndex,
              children: {
                for (final (index, label) in ['Chats', 'Work I Posted', 'My Work'].indexed)
                  index: Padding(padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Text(label, textAlign: TextAlign.center, style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12,
                      color: _tabIndex == index ? DohiveTheme.primaryTeal : const Color(0xFF5D6867)))),
              },
              onValueChanged: (value) {
                if (value == null) return;
                HapticFeedback.selectionClick();
                setState(() => _tabIndex = value);
              },
            )),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
            child: Row(children: [
              Expanded(child: Text(titles[_tabIndex], style: const TextStyle(
                color: Color(0xFF172322), fontSize: 17, fontWeight: FontWeight.w800))),
              RollingNumber(value: counts[_tabIndex], style: const TextStyle(
                color: DohiveTheme.primaryTeal, fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          ),
          Expanded(child: switch (_tabIndex) {
            0 => _buildChatsList(provider),
            1 => _buildPostedWorkList(provider),
            _ => _buildMyWorkList(provider),
          }),
        ]),
      ),
    );
  }

  Widget _buildChatsList(JobProvider provider) {
    final threads = provider.chatThreads;
    if (threads.isEmpty) {
      return DohiveEmptyState(icon: CupertinoIcons.chat_bubble_2, title: 'No active chats yet',
        message: 'Open a job or task and contact the poster to start a conversation.',
        action: TextButton(onPressed: () => provider.setTabIndex(1), child: const Text('Explore jobs')));
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
      itemCount: threads.length,
      itemBuilder: (context, index) {
        final thread = threads[index];
        return StaggeredEntrance(index: index, child: ChatThreadCard(
          thread: thread,
          onTap: () async {
            final allowed = await ensureProfileCompleted(context);
            if (!allowed || !context.mounted) return;
            Navigator.push(context, CupertinoPageRoute(builder: (_) => ChatDetailScreen(thread: thread)));
          },
          onCallTap: () {
            final uid = provider.currentUser.id;
            callPosterDirectly(context, posterName: thread.otherPartyName(uid), phoneNumber: thread.otherPartyPhone(uid));
          },
        ));
      },
    );
  }

  Widget _buildPostedWorkList(JobProvider provider) {
    final posted = provider.myPostedJobs;
    if (posted.isEmpty) {
      return DohiveEmptyState(icon: CupertinoIcons.plus_circle, title: 'You haven\'t posted work yet',
        message: 'Create a listing and review workers who are interested.',
        action: TextButton(onPressed: () => openPostWork(context), child: const Text('Post work')));
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
      itemCount: posted.length,
      itemBuilder: (context, index) {
        final job = posted[index];
        final status = provider.workStatus(job.id);
        final canReview = job.isWorkPost && job.isListingOpen && status == WorkStatus.open;
        final count = canReview ? provider.workCandidates(job.id).length : 0;
        return StaggeredEntrance(key: ValueKey(job.id), index: index, child: JobCard(
          job: job,
          statusLabel: canReview && count > 0
            ? '${status.label} · $count interested'
            : job.isWorkPost && status != WorkStatus.open ? status.label : job.listingStatus.label,
          reviewLabel: count > 0 ? 'Review Workers' : null,
        ));
      },
    );
  }

  Widget _buildMyWorkList(JobProvider provider) {
    final interests = provider.myWorkInterests;
    if (interests.isEmpty) {
      return DohiveEmptyState(icon: CupertinoIcons.briefcase,
        title: provider.workDataUnavailable ? 'Work updates are unavailable.' : 'No work activity yet',
        message: provider.workDataUnavailable ? 'Reconnect to check your latest status.' : 'Work you express interest in will appear here.',
        action: TextButton(onPressed: () => provider.setTabIndex(1), child: const Text('Find work')));
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
      itemCount: interests.length,
      itemBuilder: (context, index) {
        final interest = interests[index];
        final job = provider.findJobById(interest.jobId);
        final status = provider.workStatus(interest.jobId);
        return StaggeredEntrance(key: ValueKey(interest.jobId), index: index, child: job == null
          ? DohiveSurfaceCard(child: ListTile(
            title: Text(interest.jobTitle),
            subtitle: Text(interest.selected ? interest.statusFor(status) : 'Listing unavailable'),
          ))
          : JobCard(job: job, statusLabel: status == WorkStatus.open && !job.isListingOpen
            ? job.listingStatus.label : interest.statusFor(status)));
      },
    );
  }
}
