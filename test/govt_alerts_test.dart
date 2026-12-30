import 'package:dohive/models/govt_job_notice.dart';
import 'package:dohive/models/job_model.dart';
import 'package:dohive/providers/govt_alerts_provider.dart';
import 'package:dohive/providers/job_provider.dart';
import 'package:dohive/screens/govt_alert_settings_screen.dart';
import 'package:dohive/screens/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Government alerts are hidden until opt-in and after opt-out', (
    tester,
  ) async {
    final alerts = _GovtAlerts();
    final jobs = JobProvider();
    await jobs.postNewJob(
      JobModel.fromMap({
        'title': 'Clerk Recruitment',
        'isGovt': true,
        'isAdminPosted': true,
      }, 'govt_clerk'),
    );
    addTearDown(alerts.dispose);
    addTearDown(jobs.dispose);

    Future<void> show(Widget screen) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<GovtAlertsProvider>.value(value: alerts),
            ChangeNotifierProvider<JobProvider>.value(value: jobs),
          ],
          child: MaterialApp(key: ValueKey(screen.runtimeType), home: screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(const NotificationsScreen());
    expect(find.text('Clerk Recruitment'), findsNothing);
    expect(jobs.findJobById('govt_clerk'), isNotNull);

    await show(const GovtAlertSettingsScreen());
    final toggle = find.byType(Switch);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isTrue);

    await show(const NotificationsScreen());
    expect(find.text('Clerk Recruitment'), findsOneWidget);

    await show(const GovtAlertSettingsScreen());
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await show(const NotificationsScreen());
    expect(find.text('Clerk Recruitment'), findsNothing);
    expect(jobs.findJobById('govt_clerk'), isNotNull);
  });
}

class _GovtAlerts extends GovtAlertsProvider {
  _GovtAlerts() : super(null) {
    ready = true;
    notices = const [
      GovtJobNotice(
        jobId: 'govt_clerk',
        title: 'Clerk Recruitment',
        department: 'Recruitment Board',
      ),
    ];
  }

  bool _enabled = false;

  @override
  bool get enabled => _enabled;

  @override
  bool get supportsPush => false;

  @override
  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
  }
}
