import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../providers/job_provider.dart';

String maskAadhaar(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  return digits.length > 4
      ? '•••• •••• ${digits.substring(digits.length - 4)}'
      : '—';
}

class AdminKycReviewScreen extends StatefulWidget {
  const AdminKycReviewScreen({super.key, required this.user});

  final UserModel user;

  @override
  State<AdminKycReviewScreen> createState() => _AdminKycReviewScreenState();
}

class _AdminKycReviewScreenState extends State<AdminKycReviewScreen> {
  bool _revealNumber = false;
  bool _showDocument = false;
  bool _saving = false;

  Future<void> _review(String status) async {
    if (_saving) return;
    final provider = context.read<JobProvider>();
    String? note;
    if (status == 'rejected') {
      final reasonForm = GlobalKey<FormState>();
      var reason = '';
      note = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Request a verification update'),
          content: Form(
            key: reasonForm,
            child: TextFormField(
              autofocus: true,
              maxLines: 3,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Reason shown to the user',
                hintText: 'Describe what they need to update.',
              ),
              onChanged: (value) => reason = value,
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Enter a reason' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (reasonForm.currentState!.validate()) {
                  Navigator.pop(context, reason.trim());
                }
              },
              child: const Text('Send Reason'),
            ),
          ],
        ),
      );
      if (note == null || !mounted) return;
    }
    setState(() => _saving = true);
    final ok = await provider.updateUserKycStatus(
      widget.user.id,
      status,
      note: note,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(
        context,
        status == 'verified'
            ? 'Verification approved.'
            : 'Verification update requested.',
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t save the review. Try again.')),
      );
    }
  }

  Widget _document(String imageUrl) {
    Widget unavailable(BuildContext context, Object error, StackTrace? trace) =>
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Document preview unavailable.'),
        );
    final image = imageUrl.startsWith('https://')
        ? Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: unavailable,
          )
        : !kIsWeb && !Uri.parse(imageUrl).hasScheme
        ? Image.file(
            File(imageUrl),
            fit: BoxFit.contain,
            errorBuilder: unavailable,
          )
        : const Text('Document preview unavailable.');
    return SizedBox(height: 260, child: InteractiveViewer(child: image));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobProvider>();
    if (!provider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Verification Review')),
        body: const Center(child: Text('Admin access required.')),
      );
    }
    final user =
        provider.allUsers
            .where((user) => user.id == widget.user.id)
            .firstOrNull ??
        widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Review')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(user.name, style: Theme.of(context).textTheme.headlineSmall),
            Text(
              user.kycStatus == 'not_submitted'
                  ? 'Not submitted'
                  : user.kycStatus,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Name on Aadhaar'),
              subtitle: Text(user.nameAsPerAadhaar),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aadhaar number'),
              subtitle: Text(
                _revealNumber
                    ? user.aadhaarNumber
                    : maskAadhaar(user.aadhaarNumber),
              ),
              trailing: user.aadhaarNumber.isEmpty
                  ? null
                  : TextButton(
                      onPressed: () =>
                          setState(() => _revealNumber = !_revealNumber),
                      child: Text(_revealNumber ? 'Mask' : 'Reveal'),
                    ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date of birth'),
              subtitle: Text(user.dob),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Address'),
              subtitle: Text(user.presentAddress),
            ),
            if (user.kycNote.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Previous review reason'),
                subtitle: Text(user.kycNote),
              ),
            if (user.aadhaarImageUrl.isNotEmpty) ...[
              OutlinedButton.icon(
                onPressed: () => setState(() => _showDocument = !_showDocument),
                icon: const Icon(Icons.badge_outlined),
                label: Text(_showDocument ? 'Hide Document' : 'View Document'),
              ),
              if (_showDocument) _document(user.aadhaarImageUrl),
            ] else
              const Text('No document was submitted.'),
            const SizedBox(height: 16),
            if (user.kycStatus != 'verified' &&
                user.kycStatus != 'not_submitted')
              FilledButton(
                onPressed: _saving ? null : () => _review('verified'),
                child: const Text('Approve Verification'),
              ),
            if (user.kycStatus != 'not_submitted')
              OutlinedButton(
                onPressed: _saving ? null : () => _review('rejected'),
                child: const Text('Request Update'),
              ),
          ],
        ),
      ),
    );
  }
}
