import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../models/govt_job_notice.dart';
import '../models/job_model.dart';
import '../services/govt_alert_service.dart';

typedef GovtPushEvent = ({
  String jobId,
  String title,
  String recipientUid,
  bool opened,
});

class GovtAlertsProvider extends ChangeNotifier with WidgetsBindingObserver {
  GovtAlertsProvider(this._service) {
    final service = _service;
    if (service == null) return;
    _subscriptions.add(service.auth.authStateChanges().listen(_changeUser));
    if (!supportsPush) return;
    WidgetsBinding.instance.addObserver(this);
    _subscriptions.add(
      FirebaseMessaging.instance.onRegistered.listen((fid) {
        unawaited(_syncPush(registeredFid: fid));
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((message) {
        _receivePush(message, opened: false);
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _receivePush(message, opened: true);
      }),
    );
    unawaited(_readInitialPush());
  }

  final GovtAlertService? _service;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final _pushEvents = StreamController<GovtPushEvent>.broadcast();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _preference;
  StreamSubscription<List<GovtJobNotice>>? _notices;
  RemoteMessage? _pendingOpen;
  String? _uid;
  Timestamp? _since;
  int _inboxGeneration = 0;
  bool _disposed = false;
  bool _syncingPush = false;

  bool ready = false;
  bool saving = false;
  bool pushEnabled = false;
  bool inboxLoading = false;
  bool inboxError = false;
  List<GovtJobNotice> notices = [];

  bool get enabled => ready && _since != null;
  bool get supportsPush => GovtAlertService.supportsPush;
  Stream<GovtPushEvent> get pushEvents => _pushEvents.stream;
  bool canShowPush(GovtPushEvent event) =>
      enabled && event.recipientUid == _uid;

  void _changeUser(User? user) {
    final uid = user?.uid;
    _uid = uid;
    ready = false;
    pushEnabled = false;
    saving = false;
    _since = null;
    final previous = _preference;
    if (previous != null) unawaited(previous.cancel());
    _changeInbox(null);
    _notify();
    if (uid == null) return;

    _preference = _service!
        .watchPreference(uid)
        .listen(
          (snapshot) {
            if (_uid != uid || _disposed) return;
            // A cached opt-in may have been turned off from another device.
            if (snapshot.metadata.isFromCache) {
              ready = false;
              _changeInbox(null);
              _notify();
              return;
            }
            final wasEnabled = enabled;
            final data = snapshot.data();
            final timestamp = data?['enabledSince'];
            final since = data?['enabled'] == true && timestamp is Timestamp
                ? timestamp
                : null;
            ready = true;
            _changeInbox(since);
            _notify();
            final pending = _pendingOpen;
            _pendingOpen = null;
            if (pending != null) _receivePush(pending, opened: true);
            if (!wasEnabled && enabled && !saving) unawaited(_syncPush());
          },
          onError: (Object _) {
            if (_uid != uid || _disposed) return;
            ready = false;
            _changeInbox(null);
            _notify();
          },
        );
  }

  void _changeInbox(Timestamp? since) {
    if (_since == since && (since != null || _notices == null)) return;
    _since = since;
    final generation = ++_inboxGeneration;
    final previous = _notices;
    _notices = null;
    if (previous != null) unawaited(previous.cancel());
    notices = [];
    inboxError = false;
    inboxLoading = since != null;
    if (since == null) return;
    _notices = _service!
        .watchNotices(since)
        .listen(
          (items) {
            if (generation != _inboxGeneration || _disposed) return;
            notices = items;
            inboxLoading = false;
            inboxError = false;
            _notify();
          },
          onError: (Object _) {
            if (generation != _inboxGeneration || _disposed) return;
            notices = [];
            inboxLoading = false;
            inboxError = true;
            _notify();
          },
        );
  }

  Future<void> setEnabled(bool value) async {
    if (!ready || saving || enabled == value) return;
    final uid = _uid;
    saving = true;
    _notify();
    try {
      await _service!.setEnabled(value);
      if (_uid != uid || _disposed) return;
      if (value && supportsPush && uid != null) {
        await _syncPush(requestPermission: true);
      } else {
        _changeInbox(null);
        pushEnabled = false;
      }
    } finally {
      if (_uid == uid && !_disposed) {
        saving = false;
        _notify();
      }
    }
  }

  Future<void> enablePhoneNotifications() => _syncPush(requestPermission: true);

  Future<void> _syncPush({
    bool requestPermission = false,
    String? registeredFid,
  }) async {
    final uid = _uid;
    if (uid == null ||
        _disposed ||
        !supportsPush ||
        _syncingPush ||
        (!enabled && !requestPermission)) {
      return;
    }
    _syncingPush = true;
    try {
      final registered = await _service!.syncPushDevice(
        uid,
        requestPermission: requestPermission,
        registeredFid: registeredFid,
      );
      if (_uid == uid && !_disposed) pushEnabled = registered;
    } catch (_) {
      if (_uid == uid && !_disposed) pushEnabled = false;
    } finally {
      _syncingPush = false;
      _notify();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_syncPush());
  }

  Future<void> _readInitialPush() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null) _receivePush(message, opened: true);
    } catch (_) {
      // The in-app notifications list is available without native messaging.
    }
  }

  void _receivePush(RemoteMessage message, {required bool opened}) {
    if (_disposed || message.data['kind'] != 'govt_job') return;
    final jobId = message.data['jobId'];
    final recipientUid = message.data['recipientUid'];
    if (recipientUid is! String ||
        jobId is! String ||
        !RegExp(r'^govt_[A-Za-z0-9_-]+$').hasMatch(jobId)) {
      return;
    }
    if (opened && !ready) {
      _pendingOpen = message;
      return;
    }
    final event = (
      jobId: jobId,
      title: message.notification?.body ?? 'New government job',
      recipientUid: recipientUid,
      opened: opened,
    );
    if (canShowPush(event)) _pushEvents.add(event);
  }

  Future<JobModel?> openNotice(String jobId) async {
    final uid = _uid;
    if (!enabled) return null;
    final job = await _service!.getJob(jobId);
    return enabled &&
            uid == _uid &&
            job?.isGovt == true &&
        job?.isAdminPosted == true &&
        job?.visibility != ListingVisibility.hidden
        ? job
        : null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (supportsPush) WidgetsBinding.instance.removeObserver(this);
    for (final subscription in [..._subscriptions, ?_preference, ?_notices]) {
      unawaited(subscription.cancel());
    }
    unawaited(_pushEvents.close());
    super.dispose();
  }
}
