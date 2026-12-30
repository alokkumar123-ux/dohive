import 'package:dohive/models/job_model.dart';
import 'package:dohive/models/user_model.dart';
import 'package:dohive/models/work_interest.dart';
import 'package:dohive/providers/job_provider.dart';
import 'package:dohive/screens/activity_screen.dart';
import 'package:dohive/widgets/job_card.dart';
import 'package:flutter/cupertino.dart' show CupertinoDialogAction;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  final job = JobModel.fromMap({
    'title': 'Paint a room',
    'companyCategory': 'Work Posted • Home Repair',
    'postedByUserId': 'poster',
  }, 'work_1');

  testWidgets('Worker sends interest and tracks assignment in My Work', (
    tester,
  ) async {
    final provider = _WorkProvider(job, 'worker');
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider, Scaffold(body: JobCard(job: job))));
    await tester.tap(find.text(job.title));
    await tester.pumpAndSettle();

    final expressInterest = find.text('Express interest');
    await tester.ensureVisible(expressInterest);
    await tester.tap(expressInterest);
    await tester.pumpAndSettle();
    expect(find.text('Interest sent'), findsOneWidget);
    expect(expressInterest, findsNothing);

    await tester.pumpWidget(_app(provider, const ActivityScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Work'));
    await tester.pumpAndSettle();
    expect(find.text('Interest sent'), findsOneWidget);

    provider.assign();
    await tester.pumpAndSettle();
    expect(find.text('Assigned'), findsOneWidget);

    await provider.completeWork(job);
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('Poster selects one worker and marks work completed', (
    tester,
  ) async {
    final provider = _WorkProvider(job, 'poster');
    addTearDown(provider.dispose);
    await provider.expressWorkInterest(job);
    await tester.pumpWidget(_app(provider, const ActivityScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Work I Posted'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(job.title));
    await tester.pumpAndSettle();

    final select = find.text('Select');
    await tester.ensureVisible(select);
    await tester.tap(select);
    await tester.pumpAndSettle();
    final confirmSelection = find.text('Hold to select worker');
    await tester.tap(confirmSelection);
    await tester.pumpAndSettle();
    expect(confirmSelection, findsOneWidget);
    final selectionHold = await tester.startGesture(
      tester.getCenter(confirmSelection),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await selectionHold.up();
    await tester.pumpAndSettle();
    expect(find.text('Selected worker: Asha'), findsOneWidget);
    expect(select, findsNothing);

    final markComplete = find.text('Mark completed');
    await tester.ensureVisible(markComplete);
    await tester.tap(markComplete);
    await tester.pumpAndSettle();
    final completionHold = await tester.startGesture(
      tester.getCenter(find.text('Hold to mark completed')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await completionHold.up();
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(markComplete, findsNothing);
  });
}

Widget _app(_WorkProvider provider, Widget home) =>
    ChangeNotifierProvider<JobProvider>.value(
      value: provider,
      child: MaterialApp(key: ValueKey(home.runtimeType), home: home),
    );

class _WorkProvider extends JobProvider {
  _WorkProvider(this.job, String uid)
    : currentUser = UserModel(id: uid, isProfileComplete: true);

  final JobModel job;

  @override
  final UserModel currentUser;

  WorkStatus _status = WorkStatus.open;
  WorkInterest? _interest;

  @override
  List<JobModel> get myPostedJobs => [job];

  @override
  List<WorkInterest> get myWorkInterests => [?_interest];

  @override
  JobModel? findJobById(String jobId) => jobId == job.id ? job : null;

  @override
  WorkStatus workStatus(String jobId) => _status;

  @override
  WorkInterest? myWorkInterest(String jobId) =>
      currentUser.id == 'worker' ? _interest : null;

  @override
  List<WorkInterest> workCandidates(String jobId) => [?_interest];

  @override
  Future<void> expressWorkInterest(JobModel job) async {
    _interest = WorkInterest(
      jobId: job.id,
      jobTitle: job.title,
      workerId: 'worker',
      workerName: 'Asha',
      selected: false,
    );
    notifyListeners();
  }

  void assign() {
    _status = WorkStatus.assigned;
    _interest = WorkInterest(
      jobId: job.id,
      jobTitle: job.title,
      workerId: 'worker',
      workerName: 'Asha',
      selected: true,
    );
    notifyListeners();
  }

  @override
  Future<void> selectWorker(JobModel job, WorkInterest candidate) async {
    assign();
  }

  @override
  Future<void> completeWork(JobModel job) async {
    _status = WorkStatus.completed;
    notifyListeners();
  }
}
