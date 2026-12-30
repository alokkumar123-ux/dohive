import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/job_model.dart';
import '../providers/govt_alerts_provider.dart';
import '../providers/job_provider.dart';
import 'chat_detail_screen.dart';
import 'job_detail_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<GovtAlertsProvider>();
    final jobs = context.watch<JobProvider>();
    final uid = jobs.currentUser.id;
    final chats = jobs.chatThreads.take(3).toList();
    final notices = alerts.notices.where(
      (notice) => jobs.findJobById(notice.jobId)?.isListingOpen == true,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (alerts.enabled) ...[
            const ListTile(title: Text('Government Exam Updates')),
            if (alerts.inboxLoading)
              const Center(child: CupertinoActivityIndicator())
            else if (alerts.inboxError)
              const ListTile(
                subtitle: Text('Government job alerts couldn’t be loaded.'),
              )
            else if (notices.isEmpty)
              const ListTile(
                subtitle: Text('No new government jobs since you opted in.'),
              ),
            for (final notice in notices)
              ListTile(
                leading: const Icon(Icons.account_balance_outlined),
                title: Text(notice.title),
                subtitle: Text(notice.department),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context)
                        .push(govtNoticeRoute(alerts, notice.jobId)),
              ),
            const Divider(),
          ],
          const ListTile(title: Text('Recent Chats')),
          if (chats.isEmpty) const ListTile(subtitle: Text('No recent chats.')),
          for (final thread in chats)
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: Text(thread.otherPartyName(uid)),
              subtitle: Text(
                thread.lastMessage,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => ChatDetailScreen(thread: thread),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Route<void> govtNoticeRoute(GovtAlertsProvider alerts, String jobId) {
  final job = alerts.openNotice(jobId);
  return CupertinoPageRoute<void>(
    builder: (_) => FutureBuilder<JobModel?>(
      future: job,
      builder: (context, result) {
        final listing = result.data;
        if (listing != null) return JobDetailScreen(job: listing);
        return Scaffold(
          appBar: AppBar(title: const Text('Government Job')),
          body: Center(
            child: result.connectionState != ConnectionState.done
                ? const CupertinoActivityIndicator()
                : Text(
                    result.hasError
                        ? 'Couldn’t load this opening. Check your connection.'
                        : 'This opening is unavailable.',
                  ),
          ),
        );
      },
    ),
  );
}
