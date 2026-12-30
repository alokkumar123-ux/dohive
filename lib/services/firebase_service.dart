import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart' show FirebaseFunctionsException;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/application_model.dart';
import '../models/chat_model.dart';
import '../models/job_model.dart';
import '../models/user_model.dart';
import 'govt_alert_service.dart';
import 'work_service.dart';

/// Service layer for Dohive backed by Firebase Auth, Cloud Firestore & Storage.
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  bool _isFirebaseInitialized = false;
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  FirebaseStorage? _storage;
  String? _lastError;

  bool get isLiveFirebase => _isFirebaseInitialized && _firestore != null;
  
  Stream<UserModel> watchUserProfile(String uid) =>
      _firestore!.collection('users').doc(uid).snapshots()
          .where((doc) => doc.exists)
          .map((doc) => UserModel.fromMap(doc.data()!, uid));
  WorkService? get work => isLiveFirebase ? WorkService(_firestore!) : null;
  String? get lastError => _lastError;

  User? get currentAuthUser => isLiveFirebase ? _auth?.currentUser : null;

  Stream<User?> get authStateChanges =>
      isLiveFirebase && _auth != null ? _auth!.authStateChanges() : const Stream.empty();

  /// Initialize Firebase with generated DefaultFirebaseOptions.
  Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _firestore = FirebaseFirestore.instance;
      _auth = FirebaseAuth.instance;
      final bucket = DefaultFirebaseOptions.currentPlatform.storageBucket;
      _storage = (bucket != null && bucket.isNotEmpty)
          ? FirebaseStorage.instanceFor(bucket: bucket)
          : FirebaseStorage.instance;
      _isFirebaseInitialized = true;
      debugPrint(
        'Firebase connected to project: ${DefaultFirebaseOptions.currentPlatform.projectId}',
      );
    } catch (e) {
      _isFirebaseInitialized = false;
      debugPrint('Firebase initialization fallback to local mode: $e');
    }
  }

  /// Send OTP to mobile number via Firebase Phone Auth
  Future<ConfirmationResult> sendWebOtp(String phoneNumber) async {
    if (!isLiveFirebase || _auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-initialized',
        message: 'Firebase Phone Auth is unavailable.',
      );
    }
    return _auth!.signInWithPhoneNumber(phoneNumber);
  }

  /// Send OTP with the native phone verification flow.
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    int? forceResendingToken,
    required void Function(PhoneAuthCredential credential) verificationCompleted,
    required void Function(FirebaseAuthException e) verificationFailed,
    required void Function(String verificationId, int? resendToken) codeSent,
    required void Function(String verificationId) codeAutoRetrievalTimeout,
  }) async {
    if (!isLiveFirebase || _auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-initialized',
        message: 'Firebase Auth is not initialized on this platform.',
      );
    }

    await _auth!.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      forceResendingToken: forceResendingToken,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
    );
  }

  /// Verify OTP code and sign in
  Future<UserCredential?> signInWithOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    if (!isLiveFirebase || _auth == null) return null;
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return _auth!.signInWithCredential(credential);
  }

  /// Sign in with auto-retrieved credential
  Future<UserCredential?> signInWithCredential(
    PhoneAuthCredential credential,
  ) async {
    if (!isLiveFirebase || _auth == null) return null;
    return _auth!.signInWithCredential(credential);
  }

  /// Sign out current user
  Future<void> signOut() async {
    if (isLiveFirebase && _auth != null) {
      final alerts = GovtAlertService.instance;
      try {
        await alerts.detachBeforeSignOut();
        await _auth!.signOut();
      } finally {
        alerts.finishSignOut();
      }
    }
  }

  /// Fetch user profile & KYC verification status from Firestore
  Future<UserModel?> fetchUserProfile(String uid) async {
    if (!isLiveFirebase) return null;
    try {
      final doc = await _firestore!.collection('users').doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!, doc.id);
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      return null;
    }
  }

  /// Save user profile & Aadhaar KYC details to Firestore (for admin verification)
  Future<bool> saveUserProfile(UserModel user) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!
          .collection('users')
          .doc(user.id)
          .set(user.toMap(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('Error saving user profile: $e');
      return false;
    }
  }

  /// Partially update ONLY viewer location fields so empty profile defaults
  /// never overwrite completed KYC / profile data in Firestore.
  Future<void> updateUserLocationOnly(
    String uid, {
    required double latitude,
    required double longitude,
    String? presentAddress,
  }) async {
    if (!isLiveFirebase) return;
    try {
      final data = <String, dynamic>{
        'id': uid,
        'latitude': latitude,
        'longitude': longitude,
      };
      if (presentAddress != null && presentAddress.trim().isNotEmpty) {
        data['presentAddress'] = presentAddress.trim();
      }
      await _firestore!
          .collection('users')
          .doc(uid)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating user location: $e');
    }
  }

  static String inferImageContentType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  static String inferImageExtension(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'png';
    if (lower.endsWith('.webp')) return 'webp';
    if (lower.endsWith('.gif')) return 'gif';
    return 'jpg';
  }

  /// Upload any image to Firebase Storage and return its HTTPS download URL.
  /// Never returns a phone local path when Firebase is live.
  Future<String?> uploadImageToStorage({
    required String storagePath,
    required String localPath,
    Uint8List? bytes,
  }) async {
    _lastError = null;
    final trimmed = localPath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (!isLiveFirebase || _storage == null) {
      return trimmed;
    }

    try {
      Uint8List? uploadBytes = bytes;
      if (uploadBytes == null || uploadBytes.isEmpty) {
        if (kIsWeb || trimmed.isEmpty) {
          _lastError = 'No readable image data was found to upload.';
          return null;
        }
        final file = File(trimmed);
        if (!await file.exists()) {
          _lastError =
              'Selected image file was removed from device cache. Please pick the photo again.';
          return null;
        }
        uploadBytes = await file.readAsBytes();
      }
      if (uploadBytes.isEmpty) {
        _lastError = 'Selected image file is empty.';
        return null;
      }

      final ref = _storage!.ref().child(storagePath);
      final snapshot = await ref.putData(
        uploadBytes,
        SettableMetadata(contentType: inferImageContentType(trimmed)),
      );
      if (snapshot.state != TaskState.success) {
        _lastError =
            'Firebase Storage upload did not finish (${snapshot.state.name}).';
        return null;
      }
      final downloadUrl = await snapshot.ref.getDownloadURL();
      if (!downloadUrl.startsWith('http')) {
        _lastError = 'Firebase Storage returned an invalid download URL.';
        return null;
      }
      return downloadUrl;
    } on FirebaseException catch (e) {
      _lastError = 'Firebase Storage (${e.code}): ${e.message ?? 'Upload failed'}';
      debugPrint('Error uploading image ($storagePath): $_lastError');
      return null;
    } catch (e) {
      _lastError = 'Failed to upload image to Firebase Storage: $e';
      debugPrint('Error uploading image ($storagePath): $e');
      return null;
    }
  }

  /// Upload Aadhaar card image to Firebase Storage and return its HTTPS download URL
  Future<String?> uploadAadhaarImage(
    String uid,
    String localPath, {
    Uint8List? bytes,
  }) async {
    final ext = inferImageExtension(localPath);
    return uploadImageToStorage(
      storagePath:
          'kyc_aadhaar/$uid/aadhaar_${DateTime.now().millisecondsSinceEpoch}.$ext',
      localPath: localPath,
      bytes: bytes,
    );
  }

  /// Upload job/work attachment images to Firebase Storage before saving to Firestore
  Future<List<String>?> uploadJobAttachmentImages(
    String jobId,
    List<String> localPaths, {
    Map<String, Uint8List>? bytesByPath,
  }) async {
    final uploadedUrls = <String>[];
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < localPaths.length; i++) {
      final path = localPaths[i];
      final ext = inferImageExtension(path);
      final url = await uploadImageToStorage(
        storagePath: 'job_attachments/$jobId/photo_${i}_$now.$ext',
        localPath: path,
        bytes: bytesByPath?[path],
      );
      if (url == null || url.isEmpty) {
        return null;
      }
      uploadedUrls.add(url);
    }
    return uploadedUrls;
  }

  /// Sync newly posted job/work to Firestore
  Future<bool> postJob(JobModel job) async {
    if (!isLiveFirebase) return true;
    try {
      _lastError = null;
      if (job.isGovt) {
        await GovtAlertService.instance.publish(job);
      } else {
        await _firestore!.collection('jobs').doc(job.id).set(job.toMap());
      }
      return true;
    } catch (e) {
      _lastError = job.isGovt
          ? 'Couldn’t publish this opening. Check the application link and try again.'
          : 'Could not save job post to Firestore.';
      debugPrint('Error saving job: $e');
      return false;
    }
  }

  /// Delete a job/work posted by the user from Firestore
  Future<bool> deleteJob(String jobId) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!.collection('jobs').doc(jobId).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting job from Firestore: $e');
      return false;
    }
  }

  Future<bool> manageListing(JobModel job, {required String operation}) async {
    if (!isLiveFirebase) return true;
    try {
      _lastError = null;
      await GovtAlertService.instance.manageListing(job, operation: operation);
      return true;
    } on FirebaseFunctionsException catch (error) {
      _lastError = error.message ?? 'Couldn’t save this listing change. Try again.';
      return false;
    } catch (error) {
      debugPrint('Error managing listing: $error');
      _lastError = 'Couldn’t save this listing change. Try again.';
      return false;
    }
  }

  /// Sync job application to Firestore
  Future<bool> submitApplication(ApplicationModel application) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!
          .collection('applications')
          .doc(application.id)
          .set(application.toMap());
      return true;
    } catch (e) {
      debugPrint('Error writing application to Firestore: $e');
      return false;
    }
  }

  /// Fetch all live jobs/work from Firestore
  Stream<List<JobModel>> watchJobs() {
    return _firestore!.collection('jobs').snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => JobModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }

  Future<List<JobModel>?> fetchRemoteJobs() async {
    if (!isLiveFirebase) return null;
    try {
      final snapshot = await _firestore!.collection('jobs').get();
      return snapshot.docs
          .map((doc) => JobModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching jobs from Firestore: $e');
      return null;
    }
  }

  /// Fetch all live applications from Firestore
  Future<List<ApplicationModel>?> fetchRemoteApplications() async {
    if (!isLiveFirebase) return null;
    try {
      final snapshot = await _firestore!.collection('applications').get();
      return snapshot.docs
          .map((doc) => ApplicationModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching applications from Firestore: $e');
      return null;
    }
  }

  /// Fetch all live chat threads from Firestore
  Future<List<ChatThread>?> fetchChatThreads() async {
    if (!isLiveFirebase) return null;
    try {
      final snapshot = await _firestore!
          .collection('chats')
          .orderBy('lastMessageAtMs', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ChatThread.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching chat threads from Firestore: $e');
      return null;
    }
  }

  /// Create or update a chat thread in Firestore
  Future<bool> saveChatThread(ChatThread thread) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!
          .collection('chats')
          .doc(thread.id)
          .set(thread.toMap(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('Error saving chat thread to Firestore: $e');
      return false;
    }
  }

  /// Watch messages inside a chat thread in real time
  Stream<List<ChatMessage>> watchThreadMessages(String threadId) {
    if (!isLiveFirebase) return const Stream.empty();
    return _firestore!
        .collection('chats')
        .doc(threadId)
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (data == null) return <ChatMessage>[];
      return ChatThread.fromMap(data, snap.id).messages;
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ADMIN PANEL OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Normalize phone numbers to their last 10 digits so "+917086652716",
  /// "917086652716", "+91 70866 52716", and "7086652716" all match cleanly.
  static String normalizePhoneDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static bool phonesMatch(String a, String b) {
    final normA = normalizePhoneDigits(a);
    final normB = normalizePhoneDigits(b);
    return normA.isNotEmpty && normB.isNotEmpty && normA == normB;
  }

  /// Checks Firestore `admins` collection (and `config/admins`) to verify
  /// whether the signed-in mobile number is authorized as an Admin.
  Future<bool> checkIsAdmin() async {
    final mobileNumber = currentAuthUser?.phoneNumber ?? '';
    if (!isLiveFirebase || mobileNumber.trim().isEmpty) return false;
    try {
      // 1. Check `admins` collection (docId or phone fields)
      final adminsSnap = await _firestore!.collection('admins').get();
      for (final doc in adminsSnap.docs) {
        final data = doc.data();
        if (data['isActive'] == false) continue;

        final candidates = [
          doc.id,
          data['phoneNumber']?.toString() ?? '',
          data['mobileNumber']?.toString() ?? '',
          data['phone']?.toString() ?? '',
          data['mobile']?.toString() ?? '',
        ];
        if (candidates.any((c) => phonesMatch(c, mobileNumber))) {
          return true;
        }
      }

      // 2. Also support `config/admins` document with `phones` / `numbers` array
      final configDoc =
          await _firestore!.collection('config').doc('admins').get();
      final cfgData = configDoc.data();
      if (cfgData != null) {
        final dynamic listField =
            cfgData['phones'] ?? cfgData['numbers'] ?? cfgData['adminNumbers'];
        if (listField is List) {
          for (final item in listField) {
            if (phonesMatch(item.toString(), mobileNumber)) return true;
          }
        } else if (listField is String) {
          if (phonesMatch(listField, mobileNumber)) return true;
        }
      }
    } catch (e) {
      debugPrint('Error checking admin status in Firestore: $e');
    }
    return false;
  }

  /// Fetch all registered admin numbers from `admins` collection
  Future<List<Map<String, dynamic>>> fetchAdminNumbers() async {
    if (!isLiveFirebase) return [];
    try {
      final snap = await _firestore!.collection('admins').get();
      return snap.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['docId'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('Error fetching admin numbers: $e');
      return [];
    }
  }

  /// Add an authorized admin mobile number to Firestore `admins` collection
  Future<bool> addAdminNumber(String phoneNumber, {String label = ''}) async {
    if (!isLiveFirebase) return true;
    try {
      final norm = normalizePhoneDigits(phoneNumber);
      if (norm.length < 10) return false;
      final formatted = phoneNumber.trim().startsWith('+')
          ? phoneNumber.trim()
          : '+91$norm';
      await _firestore!.collection('admins').doc(norm).set({
        'phoneNumber': formatted,
        'label': label.trim().isEmpty ? 'Admin' : label.trim(),
        'isActive': true,
        'addedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } catch (e) {
      debugPrint('Error adding admin number: $e');
      return false;
    }
  }

  /// Remove an admin number from Firestore `admins` collection
  Future<bool> removeAdminNumber(String docId) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!.collection('admins').doc(docId).delete();
      return true;
    } catch (e) {
      debugPrint('Error removing admin number: $e');
      return false;
    }
  }

  /// Fetch all users from Firestore `users` collection for Admin KYC review
  Future<List<UserModel>> fetchAllUsers() async {
    if (!isLiveFirebase) return [];
    try {
      final snap = await _firestore!.collection('users').get();
      return snap.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching all users: $e');
      return [];
    }
  }

  /// Approve or reject a user's Aadhaar KYC from the Admin Panel
  Future<bool> updateUserKycStatus(
    String uid,
    String kycStatus, {
    String? note,
  }) async {
    if (!isLiveFirebase) return true;
    try {
      await _firestore!.collection('users').doc(uid).set({
        'kycStatus': kycStatus,
        'kycNote': note ?? '',
        'kycReviewedAtMs': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('Error updating user KYC status: $e');
      return false;
    }
  }
}
