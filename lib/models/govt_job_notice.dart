import 'package:cloud_firestore/cloud_firestore.dart';

class GovtJobNotice {
  const GovtJobNotice({
    required this.jobId,
    required this.title,
    required this.department,
  });

  factory GovtJobNotice.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return GovtJobNotice(
      jobId: document.id,
      title: data['title'] as String,
      department: data['department'] as String,
    );
  }

  final String jobId;
  final String title;
  final String department;
}
