import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/govt_alerts_provider.dart';
import '../screens/notifications_screen.dart';

class GovtAlertBridge extends StatefulWidget {
  const GovtAlertBridge({
    super.key,
    required this.navigatorKey,
    required this.messengerKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  State<GovtAlertBridge> createState() => _GovtAlertBridgeState();
}

class _GovtAlertBridgeState extends State<GovtAlertBridge> {
  late final StreamSubscription<GovtPushEvent> _subscription;

  @override
  void initState() {
    super.initState();
    final alerts = context.read<GovtAlertsProvider>();
    _subscription = alerts.pushEvents.listen((event) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !alerts.canShowPush(event)) return;
        void open() {
          if (!alerts.canShowPush(event)) return;
          widget.navigatorKey.currentState?.push(
            govtNoticeRoute(alerts, event.jobId),
          );
        }

        if (event.opened) {
          open();
        } else {
          widget.messengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(event.title),
              action: SnackBarAction(label: 'View', onPressed: open),
            ),
          );
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
