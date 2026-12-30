import 'package:flutter_test/flutter_test.dart';
import 'package:dohive/constants/api_keys.dart';
import 'package:dohive/models/chat_model.dart';
import 'package:dohive/models/job_model.dart';
import 'package:dohive/providers/job_provider.dart';
import 'package:dohive/services/firebase_service.dart';

void main() {
  test('JobProvider starts unauthenticated with zero demo data', () {
    final provider = JobProvider();
    expect(provider.isAuthenticated, false);
    expect(provider.currentUser.isProfileComplete, false);
    expect(provider.currentUser.kycStatus, 'not_submitted');
    expect(provider.jobs, isEmpty);
    expect(provider.applications, isEmpty);
    expect(provider.currentUser.completedTasks, 0);
    expect(provider.currentUser.walletBalance, 0.0);
    expect(ApiKeys.googleMapsApiKey.isNotEmpty, true);
  });

  test('JobProvider mobile login and profile Aadhaar KYC creation flow', () async {
    final provider = JobProvider();

    await provider.onAuthSuccess(
      uid: 'uid_test_123',
      phoneNumber: '+919876543210',
    );
    expect(provider.isAuthenticated, true);
    expect(provider.currentUser.mobileNumber, '+919876543210');
    expect(provider.currentUser.isProfileComplete, false);

    final saved = await provider.saveProfileAndKyc(
      firstName: 'Arjun',
      middleName: 'Kumar',
      lastName: 'Mehta',
      mobileNumber: '+919876543210',
      presentAddress: 'Indiranagar, Bengaluru',
      aadhaarNumber: '123456789012',
      nameAsPerAadhaar: 'Arjun Kumar Mehta',
      dob: '15 Aug 1998',
      aadhaarImagePath: 'local/aadhaar_front.jpg',
    );
    expect(saved, true);
    expect(provider.currentUser.isProfileComplete, true);
    expect(provider.currentUser.name, 'Arjun Kumar Mehta');
    expect(provider.currentUser.aadhaarNumber, '123456789012');
    expect(provider.currentUser.dob, '15 Aug 1998');
    expect(provider.currentUser.kycStatus, 'pending');

    // Updating viewer GPS location must never wipe profile or KYC fields
    await provider.updateViewerLocation(
      address: 'New GPS Area',
      latitude: 24.8333,
      longitude: 92.7789,
      overwriteAddress: false,
    );
    expect(provider.currentUser.isProfileComplete, true);
    expect(provider.currentUser.firstName, 'Arjun');
    expect(provider.currentUser.aadhaarNumber, '123456789012');
    expect(provider.currentUser.presentAddress, 'Indiranagar, Bengaluru');

    await provider.signOut();
    expect(provider.isAuthenticated, false);
    expect(provider.currentUser.isProfileComplete, false);
  });

  test('JobProvider post work with map coordinates adds to Freelance and post hire adds to Private Jobs', () async {
    final provider = JobProvider();

    final workPost = JobModel(
      id: 'test_work_1',
      title: 'Fix Kitchen Pipe',
      company: 'Dohive Member',
      companyCategory: 'Work Posted • Home Repair',
      location: 'Indiranagar, Bengaluru',
      latitude: 12.9784,
      longitude: 77.6408,
      salary: '₹800',
      salaryPeriod: 'per task',
      category: 'Freelance',
      workCategory: 'Home Repair',
      workType: 'On-site',
      employmentType: 'Freelance',
      scheduledDateTime: '02 Dec 2026 • 10:30 AM',
      hasVoiceNote: true,
      voiceDuration: '0:12',
      tags: ['Freelance', 'Home Repair', 'Voice Note'],
      overview: 'Pipe leakage under kitchen sink.',
      experience: 'Open to workers',
      qualification: 'Verified Dohive profile',
      openings: 1,
      responsibilities: ['Fix sink pipe'],
      perks: ['Instant Payout'],
      deadline: '02 Dec 2026',
      postedAgo: 'Just now',
      postedByUserId: 'current_user',
    );

    await provider.postNewJob(workPost);
    expect(provider.jobs.length, 1);
    expect(provider.myPostedJobs.length, 1);
    expect(provider.filteredJobs, isEmpty); // Own posts do not show on Home/Explore
    expect(provider.jobs.first.category, 'Freelance');
    expect(provider.jobs.first.latitude, 12.9784);
    expect(provider.jobs.first.longitude, 77.6408);

    final hirePost = JobModel(
      id: 'test_hire_1',
      title: 'Packaging Assistant',
      company: 'ExpressMart',
      companyCategory: 'Private Job • Local Jobs',
      location: 'Koramangala, Bengaluru',
      latitude: 12.9352,
      longitude: 77.6245,
      salary: '₹18,000',
      category: 'Private Jobs',
      subType: 'Local Jobs',
      workType: 'On-site',
      employmentType: 'Local Jobs',
      tags: ['Private Job', 'Local Jobs', 'On-site'],
      overview: 'Help pack packages during morning shifts.',
      experience: 'Fresher welcome',
      qualification: '10th Pass',
      openings: 5,
      responsibilities: ['Pack items into boxes'],
      perks: ['Daily bonus'],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'other_user_1',
    );

    await provider.postNewJob(hirePost);
    expect(provider.jobs.length, 2);
    expect(provider.myPostedJobs.length, 1);
    expect(provider.filteredJobs.length, 1);
    expect(provider.filteredJobs.first.category, 'Private Jobs');
    expect(provider.filteredJobs.first.subType, 'Local Jobs');
  });

  test('JobProvider apply to job and section filtering work accurately', () async {
    final provider = JobProvider();

    final partTimeHire = JobModel(
      id: 'hire_pt_1',
      title: 'Evening Cashier',
      company: 'FreshMart',
      companyCategory: 'Private Job • Part Time',
      location: 'Bengaluru, Karnataka',
      salary: '₹12,000',
      category: 'Private Jobs',
      subType: 'Part Time',
      workType: 'On-site',
      employmentType: 'Part Time',
      tags: ['Private Job', 'Part Time'],
      overview: 'Evening billing support.',
      experience: '0 - 1 year',
      qualification: '12th Pass',
      openings: 2,
      responsibilities: ['Handle POS counter'],
      perks: ['Flexible hours'],
      deadline: 'Open',
      postedAgo: 'Just now',
    );

    final govtJob = JobModel(
      id: 'govt_1',
      title: 'Clerk',
      company: 'State Dept',
      companyCategory: 'Govt Dept',
      location: 'New Delhi',
      salary: '₹25,000',
      category: 'Govt Jobs',
      workType: 'On-site',
      employmentType: 'Full Time',
      isGovt: true,
      isAdminPosted: true,
      applyUrl: 'https://india.gov.in',
      tags: ['Govt Job', 'Official Portal'],
      overview: 'Admin posted govt opening.',
      experience: '0 - 1 year',
      qualification: 'Graduate',
      openings: 10,
      responsibilities: ['Office records'],
      perks: ['Govt benefits'],
      deadline: 'Open',
      postedAgo: 'Just now',
    );

    await provider.postNewJob(partTimeHire);
    await provider.postNewJob(govtJob);

    final thread = await provider.startOrOpenChat(partTimeHire);
    expect(provider.chatThreads.length, 1);
    expect(thread.jobTitle, 'Evening Cashier');

    await provider.sendMessage(thread.id, 'Hi, I am interested in this shift');
    expect(provider.chatThreads.first.messages.length, 1);
    expect(provider.chatThreads.first.lastMessage, 'Hi, I am interested in this shift');

    provider.setCategory('Govt Jobs');
    expect(provider.filteredJobs.length, 1);
    expect(provider.filteredJobs.first.isGovt, true);

    provider.setCategory('Private Jobs');
    provider.setPrivateSubFilter('Part Time');
    expect(provider.filteredJobs.length, 1);
    expect(provider.filteredJobs.first.subType, 'Part Time');
  });

  test('Circular radius limits local posts while Remote & Govt show nationwide', () async {
    final provider = JobProvider();
    // Viewer in Indiranagar, Bengaluru (12.9784, 77.6408)
    await provider.updateViewerLocation(
      address: 'Indiranagar, Bengaluru',
      latitude: 12.9784,
      longitude: 77.6408,
    );

    // Nearby Work within 10 km (Koramangala ~5 km away) -> VISIBLE
    final nearbyWork = JobModel(
      id: 'work_nearby',
      title: 'Nearby Plumber',
      company: 'Poster A',
      companyCategory: 'Work Posted',
      location: 'Koramangala, Bengaluru',
      latitude: 12.9352,
      longitude: 77.6245,
      visibilityRadiusKm: 10.0,
      isNationwide: false,
      salary: '₹500',
      category: 'Freelance',
      workType: 'On-site',
      employmentType: 'Freelance',
      tags: ['Freelance'],
      overview: 'Nearby sink repair.',
      experience: 'Any',
      qualification: 'Any',
      openings: 1,
      responsibilities: ['Fix sink'],
      perks: [],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'other_poster_1',
    );

    // Far Work within 10 km (Delhi ~1740 km away) -> HIDDEN
    final farLocalWork = JobModel(
      id: 'work_far',
      title: 'Delhi Local Helper',
      company: 'Poster B',
      companyCategory: 'Work Posted',
      location: 'Connaught Place, Delhi',
      latitude: 28.6315,
      longitude: 77.2167,
      visibilityRadiusKm: 10.0,
      isNationwide: false,
      salary: '₹700',
      category: 'Freelance',
      workType: 'On-site',
      employmentType: 'Freelance',
      tags: ['Freelance'],
      overview: 'Local shift in Delhi.',
      experience: 'Any',
      qualification: 'Any',
      openings: 1,
      responsibilities: ['Help in store'],
      perks: [],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'other_poster_2',
    );

    // Far Remote Work in Mumbai -> VISIBLE NATIONWIDE
    final remoteWork = JobModel(
      id: 'work_remote',
      title: 'Remote Video Editor',
      company: 'Poster C',
      companyCategory: 'Work Posted',
      location: 'Mumbai (Remote)',
      latitude: 19.0760,
      longitude: 72.8777,
      visibilityRadiusKm: null,
      isNationwide: true,
      salary: '₹3,000',
      category: 'Freelance',
      workType: 'Remote',
      employmentType: 'Freelance',
      tags: ['Freelance', 'Remote'],
      overview: 'Edit YouTube video remotely.',
      experience: 'Any',
      qualification: 'Any',
      openings: 1,
      responsibilities: ['Edit 10 min video'],
      perks: [],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'other_poster_3',
    );

    // Far Govt Job in Delhi -> VISIBLE NATIONWIDE
    final govtOpening = JobModel(
      id: 'govt_nationwide',
      title: 'Junior Assistant',
      company: 'Central Govt',
      companyCategory: 'Govt Dept',
      location: 'New Delhi',
      latitude: 28.6139,
      longitude: 77.2090,
      isGovt: true,
      isAdminPosted: true,
      applyUrl: 'https://india.gov.in',
      salary: '₹30,000',
      category: 'Govt Jobs',
      workType: 'On-site',
      employmentType: 'Full Time',
      tags: ['Govt Job'],
      overview: 'Nationwide govt recruitment.',
      experience: '0 - 1 year',
      qualification: 'Graduate',
      openings: 50,
      responsibilities: ['Admin work'],
      perks: [],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'admin',
    );

    await provider.postNewJob(nearbyWork);
    await provider.postNewJob(farLocalWork);
    await provider.postNewJob(remoteWork);
    await provider.postNewJob(govtOpening);

    final visibleIds = provider.filteredJobs.map((j) => j.id).toSet();
    expect(visibleIds.contains('work_nearby'), true);
    expect(visibleIds.contains('work_far'), false);
    expect(visibleIds.contains('work_remote'), true);
    expect(visibleIds.contains('govt_nationwide'), true);
  });

  test('ChatThread shows worker name/phone to poster and poster name/phone to worker', () {
    final thread = ChatThread(
      id: 'chat_1',
      jobId: 'job_1',
      jobTitle: 'House Painting',
      posterId: 'uid_poster',
      posterName: 'Aman Dey',
      posterPhone: '+919999900001',
      workerId: 'uid_worker',
      workerName: 'Alok Dey',
      workerPhone: '+919999900002',
      salary: '₹5,000',
      location: 'Karimganj, Assam',
      lastMessageAtMs: 1000,
    );

    // Poster views chat -> sees worker's name and phone (like WhatsApp)
    expect(thread.otherPartyName('uid_poster'), 'Alok Dey');
    expect(thread.otherPartyPhone('uid_poster'), '+919999900002');

    // Worker views chat -> sees poster's name and phone (like WhatsApp)
    expect(thread.otherPartyName('uid_worker'), 'Aman Dey');
    expect(thread.otherPartyPhone('uid_worker'), '+919999900001');
  });

  test('FirebaseService phone normalization and matching works across formats', () {
    expect(FirebaseService.normalizePhoneDigits('+91 70866-52716'), '7086652716');
    expect(FirebaseService.normalizePhoneDigits('07086652716'), '7086652716');
    expect(FirebaseService.phonesMatch('+917086652716', '7086652716'), true);
    expect(FirebaseService.phonesMatch('+91 70866 52716', '07086652716'), true);
    expect(FirebaseService.phonesMatch('+917086652716', '+919999900001'), false);
    expect(FirebaseService.phonesMatch('', '7086652716'), false);
  });

  test('JobProvider admin state defaults false, resets on signOut, and admin govt job publishes nationwide', () async {
    final provider = JobProvider();
    expect(provider.isAdmin, false);
    expect(provider.allUsers, isEmpty);
    expect(provider.adminNumbers, isEmpty);

    await provider.onAuthSuccess(
      uid: 'uid_user_1',
      phoneNumber: '+917086652716',
    );
    expect(provider.isAuthenticated, true);
    expect(provider.isAdmin, false);

    final govtJob = JobModel(
      id: 'govt_ssc_1',
      title: 'SSC CGL Officer',
      company: 'Staff Selection Commission',
      companyCategory: 'Central Govt',
      location: 'All India',
      salary: '₹44,900',
      salaryPeriod: 'per month',
      category: 'Govt Jobs',
      workType: 'On-site',
      employmentType: 'Full Time',
      isGovt: true,
      isAdminPosted: true,
      isNationwide: true,
      applyUrl: 'https://ssc.gov.in',
      tags: const ['Govt Jobs', 'Central Govt'],
      overview: 'Official govt notification',
      experience: 'Freshers',
      qualification: 'Graduate',
      openings: 120,
      responsibilities: const ['Central govt duties'],
      perks: const ['Govt Benefits'],
      deadline: 'Open',
      postedAgo: 'Just now',
      postedByUserId: 'admin',
    );

    final ok = await provider.postNewJob(govtJob);
    expect(ok, true);
    expect(provider.jobs.any((j) => j.id == 'govt_ssc_1' && j.isAdminPosted), true);
    expect(provider.filteredJobs.any((j) => j.id == 'govt_ssc_1'), true);

    await provider.signOut();
    expect(provider.isAuthenticated, false);
    expect(provider.isAdmin, false);
    expect(provider.allUsers, isEmpty);
    expect(provider.adminNumbers, isEmpty);
  });

  test('FirebaseService infers image MIME types and extensions and preserves HTTPS URLs', () async {
    expect(FirebaseService.inferImageContentType('photo.png'), 'image/png');
    expect(FirebaseService.inferImageContentType('photo.WEBP'), 'image/webp');
    expect(FirebaseService.inferImageContentType('scaled_123.jpg'), 'image/jpeg');
    expect(FirebaseService.inferImageExtension('photo.png'), 'png');
    expect(FirebaseService.inferImageExtension('photo.jpg'), 'jpg');

    final service = FirebaseService();
    const remoteUrl = 'https://firebasestorage.googleapis.com/v0/b/dohive-c3760.firebasestorage.app/o/test.jpg?alt=media';
    final result = await service.uploadAadhaarImage('uid_1', remoteUrl);
    expect(result, remoteUrl);
  });
}
