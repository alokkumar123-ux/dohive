class ApplicationModel {
  final String id;
  final String jobId;
  final String jobTitle;
  final String company;
  final String salary;
  final String salaryPeriod;
  final String location;
  final String appliedDate;
  final String status; // 'Under review', 'Interview scheduled', 'Accepted', 'Completed'
  final String note;

  ApplicationModel({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.company,
    required this.salary,
    this.salaryPeriod = 'per month',
    required this.location,
    required this.appliedDate,
    this.status = 'Under review',
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'jobId': jobId,
      'jobTitle': jobTitle,
      'company': company,
      'salary': salary,
      'salaryPeriod': salaryPeriod,
      'location': location,
      'appliedDate': appliedDate,
      'status': status,
      'note': note,
    };
  }

  factory ApplicationModel.fromMap(Map<String, dynamic> map, String id) {
    return ApplicationModel(
      id: id,
      jobId: map['jobId'] ?? '',
      jobTitle: map['jobTitle'] ?? '',
      company: map['company'] ?? '',
      salary: map['salary'] ?? '',
      salaryPeriod: map['salaryPeriod'] ?? 'per month',
      location: map['location'] ?? '',
      appliedDate: map['appliedDate'] ?? 'today',
      status: map['status'] ?? 'Under review',
      note: map['note'] ?? '',
    );
  }
}
