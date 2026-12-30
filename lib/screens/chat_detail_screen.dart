import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/chat_model.dart';
import '../providers/job_provider.dart';
import '../services/firebase_service.dart';
import '../utils/call_helper.dart';

class ChatDetailScreen extends StatefulWidget {
  final ChatThread thread;

  const ChatDetailScreen({super.key, required this.thread});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<String> _quickPrompts = [
    "Hi, I'm interested in this work!",
    'When do you need this done?',
    'I am nearby and ready to start.',
  ];

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    _msgController.clear();
    await Provider.of<JobProvider>(context, listen: false)
        .sendMessage(widget.thread.id, text);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    final currentUserId = provider.currentUser.id;
    final currentThread = provider.chatThreads.firstWhere(
      (t) => t.id == widget.thread.id,
      orElse: () => widget.thread,
    );
    final otherName = currentThread.otherPartyName(currentUserId);
    final otherPhone = currentThread.otherPartyPhone(currentUserId);

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        middle: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              otherName,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: DohiveTheme.textPrimary,
              ),
            ),
            Text(
              currentThread.jobTitle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: DohiveTheme.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        trailing: GestureDetector(
          onTap: () => callPosterDirectly(
            context,
            posterName: otherName,
            phoneNumber: otherPhone,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: DohiveTheme.mintSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.phone_fill,
                  size: 15,
                  color: DohiveTheme.primaryTeal,
                ),
                const SizedBox(width: 4),
                Text(
                  'Call',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DohiveTheme.primaryTeal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Pinned Job / Work Reference Strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.location_solid,
                          size: 13,
                          color: DohiveTheme.primaryTeal,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            currentThread.location,
                            style: TextStyle(
                              fontSize: 12,
                              color: DohiveTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${currentThread.salary} ${currentThread.salaryPeriod}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: DohiveTheme.primaryTeal,
                    ),
                  ),
                ],
              ),
            ),

            // Messages Stream / List
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: FirebaseService().watchThreadMessages(currentThread.id),
                builder: (context, snapshot) {
                  final messages =
                      (snapshot.hasData && snapshot.data!.isNotEmpty)
                          ? snapshot.data!
                          : currentThread.messages;

                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: DohiveTheme.mintSoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CupertinoIcons.chat_bubble_2_fill,
                                color: DohiveTheme.primaryTeal,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Chat directly with $otherName',
                              style: DohiveTheme.headingSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Discuss work details, timings, or tap Call above to speak directly.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DohiveTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: _quickPrompts.map((prompt) {
                                return GestureDetector(
                                  onTap: () => _send(prompt),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: DohiveTheme.mintBorder,
                                      ),
                                    ),
                                    child: Text(
                                      prompt,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: DohiveTheme.primaryTeal,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == currentUserId;
                      final timeStr = DateFormat('hh:mm a').format(
                        DateTime.fromMillisecondsSinceEpoch(msg.timestampMs),
                      );

                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.74,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe ? DohiveTheme.primaryTeal : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isMe ? 18 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 18),
                            ),
                            border: isMe
                                ? null
                                : Border.all(color: DohiveTheme.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                msg.text,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isMe
                                      ? Colors.white
                                      : DohiveTheme.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                timeStr,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe
                                      ? Colors.white70
                                      : DohiveTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // iMessage-style Composer
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoTextField(
                      controller: _msgController,
                      placeholder: 'Message $otherName...',
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _send(_msgController.text),
                    child: Icon(
                      CupertinoIcons.arrow_up_circle_fill,
                      color: DohiveTheme.coral,
                      size: 36,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
