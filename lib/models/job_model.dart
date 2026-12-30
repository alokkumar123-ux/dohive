import 'package:intl/intl.dart';

enum ListingVisibility { active, closed, hidden }

enum ListingStatus {
  open('Open'),
  closingSoon('Closing Soon'),
  closed('Closed'),
  hidden('Hidden');

  const ListingStatus(this.label);
  final String label;
}

class JobModel {
  final String id;
  final String title;
  final String company;
  final String companyCategory;
  final String? companyLogoUrl;
  final String location;
  final double? latitude;
  final double? longitude;
  final double? visibilityRadiusKm; // null = Nationwide
  final bool isNationwide;
  final String salary;
  final String salaryPeriod; // e.g. "per month", "per task", "per hour"
  final String category; // 'Govt Jobs', 'Private Jobs', 'Freelance'
  final String workType; // 'On-site', 'Remote', 'Hybrid'
  final String employmentType; // 'Full Time', 'Part Time', 'Both', 'Local Jobs', 'Freelance'
  final String? subType; // Under Private Jobs: 'Full Time', 'Part Time', 'Local Jobs', 'Both'
  final String? workCategory; // Under Freelance/Work: 'Home Repair', 'Delivery', etc.
  final String? scheduledDateTime; // Date & time for Work posts
  final bool hasVoiceNote;
  final String? voiceDuration;
  final List<String> attachmentImages;
  final String? applyUrl; // External official portal URL for admin-posted Govt Jobs
  final bool isAdminPosted;
  final bool isVerified;
  final bool isGovt;
  final List<String> tags;
  final String overview;
  final String experience;
  final String qualification;
  final int openings;
  final List<String> responsibilities;
  final List<String> perks;
  final String deadline;
  final String? deadlineDate;
  final ListingVisibility visibility;
  final String postedAgo;
  final String postedByUserId;
  final String posterPhone;
  bool isSaved;
  bool isApplied;

  JobModel({
    required this.id,
    required this.title,
    required this.company,
    required this.companyCategory,
    this.companyLogoUrl,
    required this.location,
    this.latitude,
    this.longitude,
    this.visibilityRadiusKm,
    this.isNationwide = false,
    required this.salary,
    this.salaryPeriod = 'per month',
    required this.category,
    required this.workType,
    required this.employmentType,
    this.subType,
    this.workCategory,
    this.scheduledDateTime,
    this.hasVoiceNote = false,
    this.voiceDuration,
    this.attachmentImages = const [],
    this.applyUrl,
    this.isAdminPosted = false,
    this.isVerified = false,
    this.isGovt = false,
    required this.tags,
    required this.overview,
    required this.experience,
    required this.qualification,
    required this.openings,
    required this.responsibilities,
    required this.perks,
    required this.deadline,
    this.deadlineDate,
    this.visibility = ListingVisibility.active,
    required this.postedAgo,
    this.postedByUserId = 'admin',
    this.posterPhone = '',
    this.isSaved = false,
    this.isApplied = false,
  });

  bool get isVisibleNationwide =>
      isGovt ||
      workType == 'Remote' ||
      isNationwide ||
      visibilityRadiusKm == null;

  bool get isWorkPost =>
      !isGovt &&
      !isAdminPosted &&
      (companyCategory == 'Work Posted' ||
          companyCategory.startsWith('Work Posted • '));

  DateTime? get governmentDeadline {
    if (!isGovt) return null;
    final date = deadlineDate ?? deadline;
    return DateFormat('yyyy-MM-dd', 'en_US').tryParseStrict(date, true) ??
        DateFormat('d MMM yyyy', 'en_US').tryParseStrict(date, true);
  }

  ListingStatus listingStatusAt(DateTime time) {
    if (visibility == ListingVisibility.hidden) return ListingStatus.hidden;
    if (visibility == ListingVisibility.closed) return ListingStatus.closed;
    final closeDate = governmentDeadline;
    if (closeDate == null) return ListingStatus.open;
    final indiaTime = time.toUtc().add(const Duration(hours: 5, minutes: 30));
    final today = DateTime.utc(indiaTime.year, indiaTime.month, indiaTime.day);
    final days = closeDate.difference(today).inDays;
    if (days < 0) return ListingStatus.closed;
    return days <= 7 ? ListingStatus.closingSoon : ListingStatus.open;
  }

  ListingStatus get listingStatus => listingStatusAt(DateTime.now());

  bool get isListingOpen =>
      visibility == ListingVisibility.active &&
      (!isGovt || listingStatus != ListingStatus.closed);

  JobModel copyWith({
    List<String>? attachmentImages,
  }) {
    return JobModel(
      id: id,
      title: title,
      company: company,
      companyCategory: companyCategory,
      companyLogoUrl: companyLogoUrl,
      location: location,
      latitude: latitude,
      longitude: longitude,
      visibilityRadiusKm: visibilityRadiusKm,
      isNationwide: isNationwide,
      salary: salary,
      salaryPeriod: salaryPeriod,
      category: category,
      workType: workType,
      employmentType: employmentType,
      subType: subType,
      workCategory: workCategory,
      scheduledDateTime: scheduledDateTime,
      hasVoiceNote: hasVoiceNote,
      voiceDuration: voiceDuration,
      attachmentImages: attachmentImages ?? this.attachmentImages,
      applyUrl: applyUrl,
      isAdminPosted: isAdminPosted,
      isVerified: isVerified,
      isGovt: isGovt,
      tags: tags,
      overview: overview,
      experience: experience,
      qualification: qualification,
      openings: openings,
      responsibilities: responsibilities,
      perks: perks,
      deadline: deadline,
      deadlineDate: deadlineDate,
      visibility: visibility,
      postedAgo: postedAgo,
      postedByUserId: postedByUserId,
      posterPhone: posterPhone,
      isSaved: isSaved,
      isApplied: isApplied,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'companyCategory': companyCategory,
      'companyLogoUrl': companyLogoUrl,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'visibilityRadiusKm': visibilityRadiusKm,
      'isNationwide': isNationwide,
      'salary': salary,
      'salaryPeriod': salaryPeriod,
      'category': category,
      'workType': workType,
      'employmentType': employmentType,
      'subType': subType,
      'workCategory': workCategory,
      'scheduledDateTime': scheduledDateTime,
      'hasVoiceNote': hasVoiceNote,
      'voiceDuration': voiceDuration,
      'attachmentImages': attachmentImages,
      'applyUrl': applyUrl,
      'isAdminPosted': isAdminPosted,
      'isVerified': isVerified,
      'isGovt': isGovt,
      'tags': tags,
      'overview': overview,
      'experience': experience,
      'qualification': qualification,
      'openings': openings,
      'responsibilities': responsibilities,
      'perks': perks,
      'deadline': deadline,
      'deadlineDate': deadlineDate,
      'visibility': visibility.name,
      'postedAgo': postedAgo,
      'postedByUserId': postedByUserId,
      'posterPhone': posterPhone,
      'isSaved': isSaved,
      'isApplied': isApplied,
    };
  }

  factory JobModel.fromMap(Map<String, dynamic> map, String id) {
    return JobModel(
      id: id,
      title: map['title'] ?? '',
      company: map['company'] ?? '',
      companyCategory: map['companyCategory'] ?? '',
      companyLogoUrl: map['companyLogoUrl'],
      location: map['location'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      visibilityRadiusKm: (map['visibilityRadiusKm'] as num?)?.toDouble(),
      isNationwide: map['isNationwide'] ?? false,
      salary: map['salary'] ?? '',
      salaryPeriod: map['salaryPeriod'] ?? 'per month',
      category: map['category'] ?? 'Private Jobs',
      workType: map['workType'] ?? 'On-site',
      employmentType: map['employmentType'] ?? 'Full Time',
      subType: map['subType'],
      workCategory: map['workCategory'],
      scheduledDateTime: map['scheduledDateTime'],
      hasVoiceNote: map['hasVoiceNote'] ?? false,
      voiceDuration: map['voiceDuration'],
      attachmentImages: List<String>.from(map['attachmentImages'] ?? []),
      applyUrl: map['applyUrl'],
      isAdminPosted: map['isAdminPosted'] ?? false,
      isVerified: map['isVerified'] ?? false,
      isGovt: map['isGovt'] ?? false,
      tags: List<String>.from(map['tags'] ?? []),
      overview: map['overview'] ?? '',
      experience: map['experience'] ?? '',
      qualification: map['qualification'] ?? '',
      openings: map['openings'] is int ? map['openings'] : int.tryParse(map['openings'].toString()) ?? 1,
      responsibilities: List<String>.from(map['responsibilities'] ?? []),
      perks: List<String>.from(map['perks'] ?? []),
      deadline: map['deadline'] ?? 'See official notice',
      deadlineDate: map['deadlineDate'] as String?,
      visibility: switch (map['visibility']) {
        'closed' => ListingVisibility.closed,
        'hidden' => ListingVisibility.hidden,
        _ => ListingVisibility.active,
      },
      postedAgo: map['postedAgo'] ?? 'Just now',
      postedByUserId: map['postedByUserId'] ?? 'admin',
      posterPhone: map['posterPhone'] ?? '',
      isSaved: map['isSaved'] ?? false,
      isApplied: map['isApplied'] ?? false,
    );
  }
}
