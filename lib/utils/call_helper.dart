import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/theme.dart';

/// Directly initiates a phone call to the job/work poster, with a clean
/// Cupertino fallback dialog if the device cannot dial or no phone was attached.
Future<void> callPosterDirectly(
  BuildContext context, {
  required String posterName,
  required String phoneNumber,
}) async {
  HapticFeedback.heavyImpact();
  final cleanPhone = phoneNumber.trim();

  if (cleanPhone.isEmpty) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Phone Number Unavailable'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            '$posterName did not attach a direct phone number on this post. Use In-App Chat to reach them instantly!',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return;
  }

  final uri = Uri(scheme: 'tel', path: cleanPhone);
  bool launched = false;
  try {
    launched = await launchUrl(uri);
  } catch (_) {
    launched = false;
  }

  if (!context.mounted) return;

  if (!launched) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Call $posterName'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text('Direct contact number:\n\n$cleanPhone'),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: cleanPhone));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Phone number copied: $cleanPhone'),
                  backgroundColor: DohiveTheme.primaryTeal,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Copy Number'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
