import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/govt_alerts_provider.dart';
import '../widgets/motion.dart';

class GovtAlertSettingsScreen extends StatelessWidget {
  const GovtAlertSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<GovtAlertsProvider>();
    final ValueChanged<bool>? onChanged = alerts.ready && !alerts.saving
        ? (value) async {
            try {
              await alerts.setEnabled(value);
            } catch (_) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Couldn’t save your alert preference. Try again.',
                  ),
                ),
              );
            }
          }
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Government Exam Updates')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          ListTile(
            title: const Text('Government exam updates'),
            subtitle: const Text(
              'Get an alert when DoHive publishes a government job.',
            ),
            enabled: onChanged != null,
            onTap: onChanged == null ? null : () => onChanged(!alerts.enabled),
            trailing: SquashSwitch(value: alerts.enabled, onChanged: onChanged),
          ),
          if (!alerts.ready)
            const ListTile(
              subtitle: Text(
                'Connect to DoHive to load your alert preference.',
              ),
            ),
          if (alerts.enabled)
            ListTile(
              leading: const Icon(Icons.notifications_none),
              title: const Text('In-app alerts'),
              subtitle: const Text(
                'New openings appear under the notification bell.',
              ),
            ),
          if (alerts.enabled && alerts.supportsPush)
            ListTile(
              leading: const Icon(Icons.phone_iphone),
              title: const Text('Phone notifications'),
              subtitle: Text(
                alerts.pushEnabled ? 'Enabled on this phone' : 'Allow notifications in your phone settings for alerts outside the app.',
              ),
              trailing: alerts.pushEnabled || alerts.saving
                  ? null
                  : TextButton(
                      onPressed: alerts.enablePhoneNotifications,
                      child: const Text('Enable'),
                    ),
            ),
        ],
      ),
    );
  }
}
