import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/govt_job_notice.dart';
import '../models/job_model.dart';

class GovtAlertService {
  GovtAlertService._();

  static final instance = GovtAlertService._();
  Future<void> _deviceSync = Future<void>.value();
  bool _detaching = false;

  static bool get supportsPush =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  HttpsCallable _call(String name) => FirebaseFunctions.instance.httpsCallable(
    name,
    options: HttpsCallableOptions(timeout: const Duration(seconds: 10)),
  );

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPreference(String uid) =>
      _db
          .collection('govtAlertPreferences')
          .doc(uid)
          .snapshots(includeMetadataChanges: true);

  Stream<List<GovtJobNotice>> watchNotices(Timestamp since) => _db
      .collection('govtJobNotices')
      .where('publishedAt', isGreaterThanOrEqualTo: since)
      .orderBy('publishedAt', descending: true)
      .limit(30)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map(GovtJobNotice.fromDocument).toList(),
      );

  Future<void> setEnabled(bool enabled) async {
    await _call('setGovtExamUpdates').call<void>({'enabled': enabled});
  }

  String newGovtJobId() {
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return 'govt_$suffix';
  }

  Future<void> publish(JobModel job) async {
    await _call('publishGovtJob').call<void>(job.toMap());
  }

  Future<void> manageListing(JobModel job, {required String operation}) async {
    await _call('manageListing').call<void>({
      'operation': operation,
      'id': job.id,
      if (operation == 'edit') 'job': job.toMap(),
      if (operation == 'visibility') 'visibility': job.visibility.name,
    });
  }

  Future<JobModel?> getJob(String jobId) async {
    final data =
        (await _db
                .collection('jobs')
                .doc(jobId)
                .get(const GetOptions(source: Source.server)))
            .data();
    return data == null ? null : JobModel.fromMap(data, jobId);
  }

  Future<bool> syncPushDevice(
    String uid, {
    bool requestPermission = false,
    String? registeredFid,
  }) async {
    if (!supportsPush || _detaching) return false;
    var registered = false;
    final previous = _deviceSync;
    final operation = previous.then((_) async {
      if (_detaching || auth.currentUser?.uid != uid) return;
      final permissions = requestPermission
          ? await _messaging.requestPermission()
          : await _messaging.getNotificationSettings();
      final status = permissions.authorizationStatus;
      if (status != AuthorizationStatus.authorized &&
          status != AuthorizationStatus.provisional) {
        await _detachRegistration();
        return;
      }
      if (_detaching || auth.currentUser?.uid != uid) return;
      if (registeredFid == null) {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          for (var attempt = 0; attempt < 4; attempt++) {
            if (await _messaging.getAPNSToken() != null) break;
            if (attempt == 3 || _detaching) return;
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        await _messaging.register().timeout(const Duration(seconds: 6));
      }
      final fid = registeredFid ?? await FirebaseInstallations.instance.getId();
      if (_detaching || auth.currentUser?.uid != uid) return;
      final result = await _call('syncGovtAlertDevice')
          .call<Object?>({'fid': fid, 'active': true});
      final data = result.data;
      registered = data is Map && data['active'] == true;
    });
    _deviceSync = operation.catchError((Object _) {});
    await operation;
    return registered;
  }

  Future<void> _detachRegistration() async {
    final fid = await FirebaseInstallations.instance.getId();
    await _call('syncGovtAlertDevice')
        .call<void>({'fid': fid, 'active': false});
  }

  Future<void> detachBeforeSignOut() async {
    if (!supportsPush) return;
    _detaching = true;
    try {
      await _deviceSync.timeout(const Duration(seconds: 3));
      await _detachRegistration().timeout(const Duration(seconds: 3));
    } catch (_) {
      // Unregister from FCM if the server mapping could not be removed.
      try {
        await _messaging.unregister().timeout(const Duration(seconds: 3));
      } catch (error) {
        debugPrint(
          'Could not detach government push device: ${error.runtimeType}',
        );
      }
    }
  }

  void finishSignOut() {
    _detaching = false;
  }
}
