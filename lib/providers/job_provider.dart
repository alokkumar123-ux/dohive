import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/application_model.dart';
import '../models/chat_model.dart';
import '../models/job_model.dart';
import '../models/user_model.dart';
import '../models/work_interest.dart';
import '../services/firebase_service.dart';
import '../services/maps_service.dart';
import '../services/work_service.dart';

class JobProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  // Main sections: 'All', 'Govt Jobs', 'Private Jobs', 'Freelance'
  String _selectedCategory = 'All';
  String get selectedCategory => _selectedCategory;

  // Sub-filters under Private Jobs: 'All', 'Full Time', 'Part Time', 'Local Jobs', 'Both'
  String _selectedPrivateSubFilter = 'All';
  String get selectedPrivateSubFilter => _selectedPrivateSubFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  bool _isProfileLoaded = false;
  bool get isProfileLoaded => _isProfileLoaded;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;

  String? _lastErrorMessage;
  String? get lastErrorMessage => _lastErrorMessage;

  List<UserModel> _allUsers = [];
  List<UserModel> get allUsers => _allUsers;

  List<Map<String, dynamic>> _adminNumbers = [];
  List<Map<String, dynamic>> get adminNumbers => _adminNumbers;

  late UserModel _currentUser;
  UserModel get currentUser => _currentUser;

  // Live jobs & work posts (no demo data)
  List<JobModel> _jobs = [];
  List<JobModel> get jobs => _jobs;

  final List<StreamSubscription<dynamic>> _workSubscriptions = [];
  Map<String, WorkStatus> _workStatuses = {};
  List<WorkInterest> _myWorkInterests = [];
  List<WorkInterest> _incomingWorkInterests = [];
  bool _workDataUnavailable = false;
  int _workSession = 0;

  List<WorkInterest> get myWorkInterests => _myWorkInterests;
  bool get workDataUnavailable => _workDataUnavailable;

  WorkStatus workStatus(String jobId) =>
      _workStatuses[jobId] ?? WorkStatus.open;

  WorkInterest? myWorkInterest(String jobId) =>
      _myWorkInterests.where((interest) => interest.jobId == jobId).firstOrNull;

  List<WorkInterest> workCandidates(String jobId) =>
      _incomingWorkInterests.where((interest) => interest.jobId == jobId).toList();

  // Live applications (legacy) & live chat threads
  List<ApplicationModel> _applications = [];
  List<ApplicationModel> get applications => _applications;

  List<ChatThread> _chatThreads = [];
  List<ChatThread> get chatThreads => _chatThreads
      .where((t) => t.posterId == _currentUser.id || t.workerId == _currentUser.id)
      .toList();

  JobProvider() {
    _initUser();
    _initSession();
  }

  Future<void> _initSession() async {
    await _syncAuthState();
    if (!_isAuthenticated) {
      await loadRemoteData();
    }
  }

  void _initUser() {
    _currentUser = UserModel(
      id: 'current_user',
      bio: 'Complete your profile & Aadhaar verification to open jobs, apply, or post work.',
    );
  }

  Future<void> _syncAuthState() async {
    final authUser = _firebaseService.currentAuthUser;
    if (authUser != null) {
      await onAuthSuccess(
        uid: authUser.uid,
        phoneNumber: authUser.phoneNumber ?? '',
      );
    }
  }

  Future<void> onAuthSuccess({
    required String uid,
    required String phoneNumber,
  }) async {
    _stopWatchingWork();
    final session = _workSession;
    _isAuthenticated = true;
    _isProfileLoaded = false;
    _currentUser = _currentUser.copyWith(
      id: uid,
      mobileNumber: phoneNumber.isNotEmpty ? phoneNumber : _currentUser.mobileNumber,
    );
    notifyListeners();

    final remoteProfile = await _firebaseService.fetchUserProfile(uid);
    if (session != _workSession) return;
    if (remoteProfile != null) {
      _currentUser = remoteProfile;
    }
    final isAdmin = await _firebaseService.checkIsAdmin();
    if (session != _workSession) return;
    _isAdmin = isAdmin;
    _isProfileLoaded = true;
    _watchWork(uid, session);
    notifyListeners();

    await loadRemoteData();
  }

  Future<void> signOut() async {
    await _firebaseService.signOut();
    _stopWatchingWork();
    _isAuthenticated = false;
    _isLoading = false;
    _isProfileLoaded = false;
    _isAdmin = false;
    _allUsers = [];
    _adminNumbers = [];
    _currentTabIndex = 0;
    _chatThreads = [];
    _applications = [];
    _initUser();
    notifyListeners();
  }

  void _watchWork(String uid, int session) {
    final work = _firebaseService.work;
    if (work == null) return;

    void listen<T>(Stream<T> stream, void Function(T) update) {
      _workSubscriptions.add(stream.listen((data) {
        if (session != _workSession) return;
        update(data);
        notifyListeners();
      }, onError: (Object error) {
        if (session != _workSession) return;
        debugPrint('Error watching work: $error');
        _workDataUnavailable = true;
        notifyListeners();
      }));
    }

    listen(_firebaseService.watchJobs(), (jobs) {
      final latest = {for (final job in jobs) job.id: job};
      final existing = <JobModel>[];
      for (final job in _jobs) {
        final updated = latest.remove(job.id);
        if (updated == null) continue;
        updated.isSaved = job.isSaved;
        existing.add(updated);
      }
      _jobs = [...latest.values, ...existing];
    });
    listen(work.watchStatuses(), (statuses) => _workStatuses = statuses);
    listen(_firebaseService.watchUserProfile(uid), (profile) => _currentUser = profile);
    listen(work.watchInterests('workerId', uid), (items) => _myWorkInterests = items);
    listen(work.watchInterests('posterId', uid), (items) => _incomingWorkInterests = items);
  }

  void _stopWatchingWork() {
    _workSession++;
    for (final subscription in _workSubscriptions) {
      unawaited(subscription.cancel());
    }
    _workSubscriptions.clear();
    _workStatuses = {};
    _myWorkInterests = [];
    _incomingWorkInterests = [];
    _workDataUnavailable = false;
  }

  @override
  void dispose() {
    _stopWatchingWork();
    super.dispose();
  }

  WorkService get _work {
    final work = _firebaseService.work;
    if (!_isAuthenticated || work == null) {
      throw const WorkFlowException('Connect and sign in to update work.');
    }
    return work;
  }

  Future<void> expressWorkInterest(JobModel job) {
    final name = [_currentUser.firstName, _currentUser.lastName]
        .where((part) => part.trim().isNotEmpty)
        .join(' ')
        .trim();
    return _work.expressInterest(
      job.id,
      _currentUser.id,
      name.isEmpty ? 'DoHive member' : name,
    );
  }

  Future<void> selectWorker(JobModel job, WorkInterest interest) =>
      _work.selectWorker(job.id, _currentUser.id, interest.workerId);

  Future<void> completeWork(JobModel job) =>
      _work.completeWork(job.id, _currentUser.id);

  Future<void> updateViewerLocation({
    required String address,
    required double latitude,
    required double longitude,
    bool overwriteAddress = true,
  }) async {
    final shouldUpdateAddress = overwriteAddress ||
        (_isProfileLoaded && _currentUser.presentAddress.trim().isEmpty);

    _currentUser = _currentUser.copyWith(
      presentAddress: shouldUpdateAddress ? address : _currentUser.presentAddress,
      latitude: latitude,
      longitude: longitude,
    );
    notifyListeners();

    if (_isAuthenticated && _currentUser.id != 'current_user') {
      await _firebaseService.updateUserLocationOnly(
        _currentUser.id,
        latitude: latitude,
        longitude: longitude,
        presentAddress: shouldUpdateAddress ? address : null,
      );
    }
  }

  Future<bool> saveProfileAndKyc({
    required String firstName,
    required String middleName,
    required String lastName,
    required String mobileNumber,
    required String presentAddress,
    double? latitude,
    double? longitude,
    required String aadhaarNumber,
    required String nameAsPerAadhaar,
    required String dob,
    required String aadhaarImagePath,
    Uint8List? aadhaarImageBytes,
    String bio = '',
    List<String> skills = const [],
  }) async {
    _lastErrorMessage = null;
    double? resolvedLat = latitude ?? _currentUser.latitude;
    double? resolvedLng = longitude ?? _currentUser.longitude;
    if ((resolvedLat == null || resolvedLng == null) &&
        presentAddress.trim().isNotEmpty) {
      final geocoded = await MapsService.geocodeAddress(presentAddress.trim());
      if (geocoded != null) {
        resolvedLat = geocoded.latitude;
        resolvedLng = geocoded.longitude;
      }
    }

    final uploadedUrl = await _firebaseService.uploadAadhaarImage(
      _currentUser.id,
      aadhaarImagePath,
      bytes: aadhaarImageBytes,
    );
    if (uploadedUrl == null ||
        uploadedUrl.isEmpty ||
        (_firebaseService.isLiveFirebase && !uploadedUrl.startsWith('http'))) {
      _lastErrorMessage = _firebaseService.lastError ??
          'Failed to upload Aadhaar photo to Firebase Storage. Please check Storage rules and network, then retry.';
      notifyListeners();
      return false;
    }

    final updated = _currentUser.copyWith(
      firstName: firstName.trim(),
      middleName: middleName.trim(),
      lastName: lastName.trim(),
      mobileNumber: mobileNumber.trim(),
      presentAddress: presentAddress.trim(),
      latitude: resolvedLat,
      longitude: resolvedLng,
      aadhaarNumber: aadhaarNumber.replaceAll(' ', '').trim(),
      nameAsPerAadhaar: nameAsPerAadhaar.trim(),
      dob: dob.trim(),
      aadhaarImageUrl: uploadedUrl,
      kycStatus: 'pending', // Admin will verify from Admin Panel
      kycNote: '',
      isProfileComplete: true,
      bio: bio.trim().isNotEmpty ? bio.trim() : _currentUser.bio,
      skills: skills.isNotEmpty ? skills : _currentUser.skills,
    );

    final ok = await _firebaseService.saveUserProfile(updated);
    if (!ok) {
      _lastErrorMessage =
          'Could not save profile to Firestore. Please try again.';
      notifyListeners();
      return false;
    }

    _currentUser = updated;
    notifyListeners();
    return true;
  }

  Future<void> loadRemoteData() async {
    if (!_firebaseService.isLiveFirebase) return;
    final session = _workSession;
    _isLoading = true;
    notifyListeners();

    if (_workSubscriptions.isEmpty) {
      final remoteJobs = await _firebaseService.fetchRemoteJobs();
      if (session != _workSession) return;
      if (remoteJobs != null) _jobs = remoteJobs;
    }

    final remoteApps = await _firebaseService.fetchRemoteApplications();
    if (session != _workSession) return;
    if (remoteApps != null) {
      _applications = remoteApps;
    }

    final remoteChats = await _firebaseService.fetchChatThreads();
    if (session != _workSession) return;
    if (remoteChats != null) {
      _chatThreads = remoteChats;
    }

    if (_isAuthenticated && _currentUser.id != 'current_user') {
      final remoteProfile = await _firebaseService.fetchUserProfile(_currentUser.id);
      if (session != _workSession) return;
      if (remoteProfile != null) {
        _currentUser = remoteProfile;
      }
      final isAdmin = await _firebaseService.checkIsAdmin();
      if (session != _workSession) return;
      _isAdmin = isAdmin;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAdminDashboardData() async {
    if (!_firebaseService.isLiveFirebase) return;
    _isLoading = true;
    notifyListeners();

    final remoteJobs = await _firebaseService.fetchRemoteJobs();
    if (remoteJobs != null) {
      _jobs = remoteJobs;
    }
    _allUsers = await _firebaseService.fetchAllUsers();
    _adminNumbers = await _firebaseService.fetchAdminNumbers();

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateUserKycStatus(
    String uid,
    String newStatus, {
    String? note,
  }) async {
    final ok = await _firebaseService.updateUserKycStatus(
      uid,
      newStatus,
      note: note,
    );
    if (ok) {
      final idx = _allUsers.indexWhere((u) => u.id == uid);
      if (idx != -1) {
        _allUsers[idx] = _allUsers[idx].copyWith(kycStatus: newStatus, kycNote: note ?? '');
      }
      if (_currentUser.id == uid) {
        _currentUser = _currentUser.copyWith(kycStatus: newStatus, kycNote: note ?? '');
      }
      notifyListeners();
    }
    return ok;
  }

  Future<bool> addAdminPhone(String phoneNumber, {String label = ''}) async {
    final ok = await _firebaseService.addAdminNumber(phoneNumber, label: label);
    if (ok) {
      _adminNumbers = await _firebaseService.fetchAdminNumbers();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> removeAdminPhone(String docId) async {
    final ok = await _firebaseService.removeAdminNumber(docId);
    if (ok) {
      _adminNumbers.removeWhere((a) => a['docId'] == docId);
      notifyListeners();
    }
    return ok;
  }

  void setTabIndex(int index) {
    _currentTabIndex = index;
    notifyListeners();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) {
      _selectedCategory = 'All';
      _selectedPrivateSubFilter = 'All';
    } else {
      _selectedCategory = category;
      if (category != 'Private Jobs') {
        _selectedPrivateSubFilter = 'All';
      }
    }
    notifyListeners();
  }

  void setPrivateSubFilter(String subFilter) {
    _selectedPrivateSubFilter = subFilter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  double? distanceToJobKm(JobModel job) {
    if (_currentUser.latitude == null ||
        _currentUser.longitude == null ||
        job.latitude == null ||
        job.longitude == null) {
      return null;
    }
    return MapsService.distanceKm(
      _currentUser.latitude!,
      _currentUser.longitude!,
      job.latitude!,
      job.longitude!,
    );
  }

  bool _isVisibleToViewer(JobModel job) {
    // Own posts live under "Work I Posted", never on Home/Explore
    if (job.postedByUserId == _currentUser.id) return false;
    if (!job.isListingOpen) return false;
    if (job.isWorkPost && workStatus(job.id) != WorkStatus.open) return false;

    // Govt Jobs, Remote work/jobs, and Nationwide posts show nationwide
    if (job.isVisibleNationwide) return true;

    // Radius-limited post: check distance when both viewer and job have coordinates
    final radiusKm = job.visibilityRadiusKm;
    if (radiusKm != null &&
        _currentUser.latitude != null &&
        _currentUser.longitude != null &&
        job.latitude != null &&
        job.longitude != null) {
      final dist = MapsService.distanceKm(
        _currentUser.latitude!,
        _currentUser.longitude!,
        job.latitude!,
        job.longitude!,
      );
      return dist <= radiusKm;
    }

    return true;
  }

  List<JobModel> get filteredJobs {
    return _jobs.where((job) {
      if (!_isVisibleToViewer(job)) return false;

      final matchesCategory =
          _selectedCategory == 'All' || job.category == _selectedCategory;

      final matchesPrivateSubFilter = _selectedCategory != 'Private Jobs' ||
          _selectedPrivateSubFilter == 'All' ||
          job.subType == _selectedPrivateSubFilter ||
          job.employmentType == _selectedPrivateSubFilter ||
          job.tags.contains(_selectedPrivateSubFilter);

      return matchesCategory && matchesPrivateSubFilter && matchesJobSearch(job, _searchQuery);
    }).toList();
  }

  bool matchesJobSearch(JobModel job, String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        job.title.toLowerCase().contains(q) ||
        job.company.toLowerCase().contains(q) ||
        job.location.toLowerCase().contains(q) ||
        (job.workCategory?.toLowerCase().contains(q) ?? false) ||
        (job.subType?.toLowerCase().contains(q) ?? false) ||
        job.tags.any((tag) => tag.toLowerCase().contains(q));
  }

  List<JobModel> get myPostedJobs =>
      _jobs.where((job) => job.postedByUserId == _currentUser.id).toList();

  List<JobModel> get nearbyWork {
    final local = <({JobModel job, double distance})>[];
    for (final job in _jobs.where((job) =>
        job.isWorkPost && job.workType != 'Remote' && _isVisibleToViewer(job))) {
      final distance = distanceToJobKm(job);
      if (distance != null && distance <= 25) {
        local.add((job: job, distance: distance));
      }
    }
    local.sort((a, b) => a.distance.compareTo(b.distance));
    return local.map((entry) => entry.job).toList();
  }

  void browseCategory(String category, {String subType = 'All'}) {
    _selectedCategory = category;
    _selectedPrivateSubFilter = subType;
    notifyListeners();
  }

  List<JobModel> get recommendedJobs =>
      _jobs.where(_isVisibleToViewer).toList();

  JobModel? get featuredJob {
    final others = recommendedJobs;
    return others.isNotEmpty ? others.first : null;
  }

  List<JobModel> get savedJobs {
    return _jobs.where((job) => job.isSaved).toList();
  }

  void toggleSave(String jobId) {
    final index = _jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      _jobs[index].isSaved = !_jobs[index].isSaved;
      notifyListeners();
    }
  }

  JobModel? findJobById(String jobId) {
    final index = _jobs.indexWhere((j) => j.id == jobId);
    return index != -1 ? _jobs[index] : null;
  }

  Future<bool> applyToJob(JobModel job, {String note = ''}) async {
    final index = _jobs.indexWhere((j) => j.id == job.id);
    if (index != -1) {
      _jobs[index].isApplied = true;
    }

    final newApp = ApplicationModel(
      id: 'app_${DateTime.now().millisecondsSinceEpoch}',
      jobId: job.id,
      jobTitle: job.title,
      company: job.company,
      salary: job.salary,
      salaryPeriod: job.salaryPeriod,
      location: job.location,
      appliedDate: 'just now',
      status: 'Under review',
      note: note,
    );

    _applications.insert(0, newApp);
    notifyListeners();

    await _firebaseService.submitApplication(newApp);
    return true;
  }

  Future<ChatThread> startOrOpenChat(JobModel job) async {
    final existingIdx = _chatThreads.indexWhere(
      (t) => t.jobId == job.id && t.workerId == _currentUser.id,
    );
    if (existingIdx != -1) {
      return _chatThreads[existingIdx];
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final thread = ChatThread(
      id: 'chat_${job.id}_${_currentUser.id}',
      jobId: job.id,
      jobTitle: job.title,
      posterId: job.postedByUserId,
      posterName: job.company,
      posterPhone: job.posterPhone,
      workerId: _currentUser.id,
      workerName: _currentUser.name,
      workerPhone: _currentUser.mobileNumber,
      salary: job.salary,
      salaryPeriod: job.salaryPeriod,
      location: job.location,
      lastMessage: 'Started chat for ${job.title}',
      lastMessageAtMs: now,
      messages: const [],
    );

    _chatThreads.insert(0, thread);
    notifyListeners();
    await _firebaseService.saveChatThread(thread);
    return thread;
  }

  Future<void> sendMessage(String threadId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final idx = _chatThreads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final msg = ChatMessage(
      id: 'msg_$now',
      senderId: _currentUser.id,
      senderName: _currentUser.name,
      text: trimmed,
      timestampMs: now,
    );

    final currentThread = _chatThreads[idx];
    final updatedThread = currentThread.copyWith(
      lastMessage: trimmed,
      lastMessageAtMs: now,
      messages: [...currentThread.messages, msg],
    );

    _chatThreads.removeAt(idx);
    _chatThreads.insert(0, updatedThread);
    notifyListeners();

    await _firebaseService.saveChatThread(updatedThread);
  }

  Future<bool> postNewJob(
    JobModel newJob, {
    Map<String, Uint8List>? attachmentBytesByPath,
  }) async {
    _lastErrorMessage = null;
    JobModel jobToSave = newJob;

    if (newJob.attachmentImages.isNotEmpty) {
      final uploadedUrls = await _firebaseService.uploadJobAttachmentImages(
        newJob.id,
        newJob.attachmentImages,
        bytesByPath: attachmentBytesByPath,
      );
      if (uploadedUrls == null ||
          (_firebaseService.isLiveFirebase &&
              uploadedUrls.any((u) => !u.startsWith('http')))) {
        _lastErrorMessage = _firebaseService.lastError ??
            'Failed to upload task photos to Firebase Storage. Please try again.';
        notifyListeners();
        return false;
      }
      jobToSave = newJob.copyWith(attachmentImages: uploadedUrls);
    }

    final ok = await _firebaseService.postJob(jobToSave);
    if (!ok) {
      _lastErrorMessage = _firebaseService.lastError ?? 'Could not save job post to Firestore.';
      notifyListeners();
      return false;
    }

    if (!_jobs.any((job) => job.id == jobToSave.id)) {
      _jobs.insert(0, jobToSave);
    }
    notifyListeners();
    return true;
  }

  Future<bool> deleteJob(String jobId) async {
    final job = findJobById(jobId);
    final work = _firebaseService.work;
    if (job?.isWorkPost == true && work != null) {
      try {
        await work.deleteOpenWork(jobId);
      } catch (error) {
        debugPrint('Error deleting work: $error');
        return false;
      }
    } else if (!await _firebaseService.deleteJob(jobId)) {
      return false;
    }
    _jobs.removeWhere((j) => j.id == jobId);
    notifyListeners();
    return true;
  }

  Future<bool> moderateListing(JobModel job, ListingVisibility visibility) async {
    final updated = JobModel.fromMap(
      {...job.toMap(), 'visibility': visibility.name},
      job.id,
    );
    return _manageListing(updated, operation: 'visibility');
  }

  Future<bool> editGovernmentJob(JobModel job) =>
      _manageListing(job, operation: 'edit');

  Future<bool> _manageListing(JobModel job, {required String operation}) async {
    _lastErrorMessage = null;
    final saved = await _firebaseService.manageListing(job, operation: operation);
    if (!saved) {
      _lastErrorMessage = _firebaseService.lastError;
      notifyListeners();
      return false;
    }
    if (!_firebaseService.isLiveFirebase) {
      final index = _jobs.indexWhere((listing) => listing.id == job.id);
      if (index >= 0) _jobs[index] = job;
    }
    notifyListeners();
    return true;
  }
}
