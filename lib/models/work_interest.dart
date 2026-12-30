enum WorkStatus {
  open('Open'),
  assigned('Assigned'),
  completed('Completed');

  const WorkStatus(this.label);

  final String label;

  static WorkStatus fromValue(Object? value) => switch (value) {
    'assigned' => assigned,
    'completed' => completed,
    _ => open,
  };
}

class WorkInterest {
  const WorkInterest({
    required this.jobId,
    required this.jobTitle,
    required this.workerId,
    required this.workerName,
    required this.selected,
  });

  final String jobId;
  final String jobTitle;
  final String workerId;
  final String workerName;
  final bool selected;

  factory WorkInterest.fromMap(Map<String, dynamic> data) => WorkInterest(
    jobId: data['jobId'] as String,
    jobTitle: data['jobTitle'] as String,
    workerId: data['workerId'] as String,
    workerName: data['workerName'] as String,
    selected: data['selected'] == true,
  );

  String statusFor(WorkStatus status) {
    if (status == WorkStatus.open) return 'Interest sent';
    return selected ? status.label : 'Another worker selected';
  }
}
