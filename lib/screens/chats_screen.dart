import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../utils/call_helper.dart';
import '../widgets/chat_thread_card.dart';
import 'chat_detail_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    final threads = provider.chatThreads;

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        middle: const Text('My Chats'),
      ),
      body: SafeArea(
        child: threads.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.chat_bubble_2,
                        size: 52,
                        color: DohiveTheme.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text('No active chats yet', style: DohiveTheme.headingSmall),
                      const SizedBox(height: 4),
                      Text(
                        'Open any work or job card and tap Chat or Call to talk directly with the poster.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: DohiveTheme.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                itemCount: threads.length,
                itemBuilder: (context, index) {
                  final thread = threads[index];
                  return ChatThreadCard(
                    thread: thread,
                    onTap: () {
                      Navigator.push(
                        context,
                        CupertinoPageRoute(
                          builder: (_) => ChatDetailScreen(thread: thread),
                        ),
                      );
                    },
                    onCallTap: () {
                      final uid = provider.currentUser.id;
                      callPosterDirectly(
                        context,
                        posterName: thread.otherPartyName(uid),
                        phoneNumber: thread.otherPartyPhone(uid),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
