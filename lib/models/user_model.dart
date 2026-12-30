class UserModel {
  final String id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String mobileNumber;
  final String presentAddress;
  final double? latitude;
  final double? longitude;
  final String aadhaarNumber;
  final String nameAsPerAadhaar;
  final String dob;
  final String aadhaarImageUrl;
  final String kycStatus; // 'not_submitted', 'pending', 'verified', 'rejected'
  final String kycNote;
  final bool isProfileComplete;

  final String role;
  final bool isOpenToOpportunities;
  final double rating;
  final int reviewsCount;
  final String bio;
  final List<String> skills;
  final int completedTasks;
  final double averageRating;
  final int happyClients;
  final bool isTopPerformer;
  final double walletBalance;

  UserModel({
    required this.id,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.mobileNumber = '',
    this.presentAddress = '',
    this.latitude,
    this.longitude,
    this.aadhaarNumber = '',
    this.nameAsPerAadhaar = '',
    this.dob = '',
    this.aadhaarImageUrl = '',
    this.kycStatus = 'not_submitted',
    this.kycNote = '',
    this.isProfileComplete = false,
    this.role = 'Member',
    this.isOpenToOpportunities = true,
    this.rating = 0.0,
    this.reviewsCount = 0,
    this.bio = '',
    this.skills = const [],
    this.completedTasks = 0,
    this.averageRating = 0.0,
    this.happyClients = 0,
    this.isTopPerformer = false,
    this.walletBalance = 0.0,
  });

  String get name {
    final parts = [firstName, middleName, lastName]
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) return parts.join(' ');
    if (mobileNumber.isNotEmpty) return mobileNumber;
    return 'Dohive Member';
  }

  String get location =>
      presentAddress.isNotEmpty ? presentAddress : 'Set your present address';

  UserModel copyWith({
    String? id,
    String? firstName,
    String? middleName,
    String? lastName,
    String? mobileNumber,
    String? presentAddress,
    double? latitude,
    double? longitude,
    String? aadhaarNumber,
    String? nameAsPerAadhaar,
    String? dob,
    String? aadhaarImageUrl,
    String? kycStatus,
    String? kycNote,
    bool? isProfileComplete,
    String? role,
    bool? isOpenToOpportunities,
    double? rating,
    int? reviewsCount,
    String? bio,
    List<String>? skills,
    int? completedTasks,
    double? averageRating,
    int? happyClients,
    bool? isTopPerformer,
    double? walletBalance,
  }) {
    return UserModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      presentAddress: presentAddress ?? this.presentAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
      nameAsPerAadhaar: nameAsPerAadhaar ?? this.nameAsPerAadhaar,
      dob: dob ?? this.dob,
      aadhaarImageUrl: aadhaarImageUrl ?? this.aadhaarImageUrl,
      kycStatus: kycStatus ?? this.kycStatus,
      kycNote: kycNote ?? this.kycNote,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      role: role ?? this.role,
      isOpenToOpportunities:
          isOpenToOpportunities ?? this.isOpenToOpportunities,
      rating: rating ?? this.rating,
      reviewsCount: reviewsCount ?? this.reviewsCount,
      bio: bio ?? this.bio,
      skills: skills ?? this.skills,
      completedTasks: completedTasks ?? this.completedTasks,
      averageRating: averageRating ?? this.averageRating,
      happyClients: happyClients ?? this.happyClients,
      isTopPerformer: isTopPerformer ?? this.isTopPerformer,
      walletBalance: walletBalance ?? this.walletBalance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'fullName': name,
      'mobileNumber': mobileNumber,
      'presentAddress': presentAddress,
      'latitude': latitude,
      'longitude': longitude,
      'aadhaarNumber': aadhaarNumber,
      'nameAsPerAadhaar': nameAsPerAadhaar,
      'dob': dob,
      'aadhaarImageUrl': aadhaarImageUrl,
      'kycStatus': kycStatus,
      'kycNote': kycNote,
      'isProfileComplete': isProfileComplete,
      'role': role,
      'isOpenToOpportunities': isOpenToOpportunities,
      'rating': rating,
      'reviewsCount': reviewsCount,
      'bio': bio,
      'skills': skills,
      'completedTasks': completedTasks,
      'averageRating': averageRating,
      'happyClients': happyClients,
      'isTopPerformer': isTopPerformer,
      'walletBalance': walletBalance,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      firstName: map['firstName'] ?? '',
      middleName: map['middleName'] ?? '',
      lastName: map['lastName'] ?? '',
      mobileNumber: map['mobileNumber'] ?? '',
      presentAddress: map['presentAddress'] ?? map['location'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      aadhaarNumber: map['aadhaarNumber'] ?? '',
      nameAsPerAadhaar: map['nameAsPerAadhaar'] ?? '',
      dob: map['dob'] ?? '',
      aadhaarImageUrl: map['aadhaarImageUrl'] ?? '',
      kycStatus: map['kycStatus'] ?? 'not_submitted',
      kycNote: map['kycNote'] as String? ?? '',
      isProfileComplete: map['isProfileComplete'] ?? false,
      role: map['role'] ?? 'Member',
      isOpenToOpportunities: map['isOpenToOpportunities'] ?? true,
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewsCount: map['reviewsCount'] ?? 0,
      bio: map['bio'] ?? '',
      skills: List<String>.from(map['skills'] ?? const []),
      completedTasks: map['completedTasks'] ?? 0,
      averageRating: (map['averageRating'] ?? 0.0).toDouble(),
      happyClients: map['happyClients'] ?? 0,
      isTopPerformer: map['isTopPerformer'] ?? false,
      walletBalance: (map['walletBalance'] ?? 0.0).toDouble(),
    );
  }
}
