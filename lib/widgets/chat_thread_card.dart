import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/chat_model.dart';
import '../providers/job_provider.dart';
import 'company_logo.dart';

class ChatThreadCard extends StatelessWidget {
  final ChatThread thread;
  final VoidCallback onTap;
  final VoidCallback onCallTap;

  const ChatThreadCard({
    super.key,
    required this.thread,
    required this.onTap,
    required this.onCallTap,
  });

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return DateFormat('hh:mm a').format(dt);
    }
    return DateFormat('dd MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        Provider.of<JobProvider>(context, listen: false).currentUser.id;
    final otherName = thread.otherPartyName(currentUserId);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DohiveTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: DohiveTheme.borderSubtle.withValues(alpha: 0.75),
          ),
          boxShadow: DohiveTheme.cardShadow,
        ),
        child: Row(
          children: [
            CompanyLogo(company: otherName, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          otherName,
                          style: DohiveTheme.headingSmall.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatTime(thread.lastMessageAtMs),
                        style: TextStyle(
                          fontSize: 11,
                          color: DohiveTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${thread.jobTitle} • ${thread.salary}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: DohiveTheme.primaryTeal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    thread.lastMessage,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DohiveTheme.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onCallTap,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: DohiveTheme.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.phone_fill,
                  color: DohiveTheme.primaryTeal,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
