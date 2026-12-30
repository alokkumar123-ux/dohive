import 'package:dohive/models/job_model.dart';
import 'package:dohive/models/user_model.dart';
import 'package:dohive/providers/govt_alerts_provider.dart';
import 'package:dohive/providers/job_provider.dart';
import 'package:dohive/screens/admin_panel_screen.dart';
import 'package:dohive/screens/job_detail_screen.dart';
import 'package:dohive/screens/main_screen.dart';
import 'package:dohive/widgets/bottom_nav_bar.dart';
import 'package:dohive/widgets/job_card.dart';
import 'package:dohive/widgets/motion.dart';
import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget _app(JobProvider jobs, Widget screen) => MultiProvider(
  providers: [
    ChangeNotifierProvider<JobProvider>.value(value: jobs),
    ChangeNotifierProvider(create: (_) => GovtAlertsProvider(null)),
  ],
  child: MaterialApp(home: screen),
);

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void _phoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Progress action morphs and restores after an operation', (
    tester,
  ) async {
    bool busy = false;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return ProgressAction(
                label: 'Post Work',
                busy: busy,
                color: Colors.teal,
                onPressed: () => update(() => busy = true),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Post Work'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    final progress = find.byType(LinearProgressIndicator);
    expect(progress, findsOneWidget);
    expect(tester.getSize(progress).height, lessThan(52));
    update(() => busy = false);
    await tester.pumpAndSettle();
    expect(progress, findsNothing);
    expect(find.text('Post Work'), findsOneWidget);
  });

  testWidgets(
    'Home starts work discovery and exposes government alert settings',
    (tester) async {
      _phoneSize(tester);
      final jobs = JobProvider();
      addTearDown(jobs.dispose);
      await jobs.updateViewerLocation(
        address: 'Pune',
        latitude: 18.52,
        longitude: 73.85,
      );
      await jobs.postNewJob(
        JobModel.fromMap({
          'title': 'Collect a delivery',
          'category': 'Freelance',
          'companyCategory': 'Work Posted • Delivery',
          'postedByUserId': 'poster',
          'latitude': 18.53,
          'longitude': 73.85,
        }, 'work_nearby'),
      );
      await tester.pumpWidget(_app(jobs, const MainScreen()));
      await tester.pumpAndSettle();
      final navigationPill = find.descendant(
        of: find.byType(DohiveBottomNavBar),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.shape is StadiumBorder,
        ),
      );
      final postButton = find.byTooltip('Post');
      expect(tester.getRect(navigationPill).left, 8);
      expect(tester.getRect(postButton).right, 352);
      final indicator = find.descendant(
        of: find.byType(DohiveBottomNavBar),
        matching: find.byType(AnimatedAlign),
      );
      expect(
        tester.widget<AnimatedAlign>(indicator).alignment,
        Alignment.centerLeft,
      );
      expect(find.text('Recommended for you'), findsOneWidget);
      expect(find.text('Collect a delivery'), findsOneWidget);
      expect(find.text('Govt Jobs'), findsOneWidget);
      expect(find.text('Private Jobs'), findsOneWidget);
      expect(find.text('Local Jobs'), findsOneWidget);
      expect(find.text('Freelance'), findsNothing);
      expect(find.text('Part Time'), findsNothing);

      await tester.tap(find.byTooltip('Explore'));
      await tester.pumpAndSettle();
      expect(jobs.currentTabIndex, 1);
      expect(
        (tester.widget<AnimatedAlign>(indicator).alignment as Alignment).x,
        closeTo(-1 / 3, .001),
      );
      await tester.tap(find.byTooltip('Activity'));
      await tester.pumpAndSettle();
      expect(jobs.currentTabIndex, 3);
      expect(find.byTooltip('Profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(jobs.currentTabIndex, 0);

      final search = find.byType(TextField);
      await tester.enterText(search, 'delivery');
      await tester.pumpAndSettle();
      expect(find.text('Search results'), findsOneWidget);
      expect(find.text('Collect a delivery'), findsOneWidget);
      await tester.enterText(search, '');
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsLabel(
          'More opportunities, a brighter tomorrow. Let’s Go',
        ),
      );
      await tester.pumpAndSettle();
      expect(jobs.selectedCategory, 'Freelance');
      expect(find.text('Explore Jobs & Work'), findsOneWidget);

      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Local Jobs'));
      await tester.pumpAndSettle();
      expect(jobs.selectedCategory, 'Private Jobs');
      expect(jobs.selectedPrivateSubFilter, 'Local Jobs');

      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Freelance'), findsOneWidget);
      await tester.tap(find.text('Part Time'));
      await tester.pumpAndSettle();
      expect(jobs.selectedPrivateSubFilter, 'Part Time');

      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Govt Jobs'));
      await tester.pumpAndSettle();
      expect(find.text('Get Government Exam Updates'), findsOneWidget);
      await tester.tap(find.text('Get Government Exam Updates'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    },
  );

  testWidgets('Work details are visible before the profile check', (
    tester,
  ) async {
    final jobs = JobProvider();
    addTearDown(jobs.dispose);
    final work = JobModel.fromMap({
      'title': 'Repair a tap',
      'companyCategory': 'Work Posted • Home Repair',
      'postedByUserId': 'poster',
      'salary': '₹800',
    }, 'work_view');
    await tester.pumpWidget(_app(jobs, Scaffold(body: JobCard(job: work))));
    await tester.tap(find.text(work.title));
    await tester.pumpAndSettle();
    expect(find.byType(JobDetailScreen), findsOneWidget);
    expect(find.text('Complete Your Profile First'), findsNothing);

    await tester.tap(find.text('Express interest'));
    await tester.pumpAndSettle();
    expect(find.text('Complete Your Profile First'), findsOneWidget);
  });

  testWidgets('Manage Post opens the newly published listing', (tester) async {
    _phoneSize(tester);
    final jobs = JobProvider();
    addTearDown(jobs.dispose);
    await jobs.onAuthSuccess(uid: 'poster', phoneNumber: '+910000000000');
    await jobs.saveProfileAndKyc(
      firstName: 'Asha',
      middleName: '',
      lastName: 'Das',
      mobileNumber: '+910000000000',
      presentAddress: 'Pune',
      latitude: 18.52,
      longitude: 73.85,
      aadhaarNumber: '123456789012',
      nameAsPerAadhaar: 'Asha Das',
      dob: '01 Jan 1990',
      aadhaarImagePath: 'test-document.png',
    );
    await tester.pumpWidget(_app(jobs, const MainScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Post'));
    await tester.pumpAndSettle();

    Finder input(String hint) => find.byWidgetPredicate(
      (widget) =>
          widget is CupertinoTextField &&
          (widget.placeholder?.contains(hint) ?? false),
    );
    for (final (hint, value) in [
      ('Fix kitchen sink', 'Design a logo'),
      ('what needs to be done', 'Create a colour and monochrome version.'),
      ('800 or 2500', '500'),
    ]) {
      final field = input(hint);
      await _reveal(tester, field);
      await tester.enterText(field, value);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
    tester.widget<CupertinoTextField>(input('Type street')).controller!.text =
        'Remote';
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Post'));
    await tester.pumpAndSettle();
    expect(find.byType(JobDetailScreen), findsOneWidget);
    expect(find.text('Design a logo'), findsOneWidget);
    expect(find.textContaining('Interested workers'), findsOneWidget);
  });

  testWidgets('Admin previews, publishes, and hides a government opening', (
    tester,
  ) async {
    _phoneSize(tester);
    final admin = _AdminProvider();
    addTearDown(admin.dispose);
    await tester.pumpWidget(_app(admin, const AdminPanelScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Govt Jobs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Government Job'));
    await tester.pumpAndSettle();

    for (final (label, input) in [
      ('Job title', 'Clerk intake'),
      ('Department', 'Recruitment Board'),
      ('Pay', '20000'),
      ('Official application link', 'https://example.gov.in/recruitment'),
    ]) {
      final field = _field(label);
      await _reveal(tester, field);
      await tester.enterText(field, input);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
    final preview = find.text('Preview Opening');
    final deadline = find.text('Application deadline');
    await _reveal(tester, deadline);
    await tester.tap(deadline);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await _reveal(tester, preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(admin.jobs, isEmpty);
    expect(find.text('Clerk intake'), findsOneWidget);
    final listingPreview = find.text('View Listing Preview');
    await _reveal(tester, listingPreview);
    await tester.tap(listingPreview);
    await tester.pumpAndSettle();
    expect(find.text('Listing Preview'), findsOneWidget);
    Navigator.of(tester.element(find.byType(JobDetailScreen))).pop();
    await tester.pumpAndSettle();
    final publish = find.text('Publish & Notify Subscribers');
    await _reveal(tester, publish);
    await tester.tap(publish);
    await tester.pumpAndSettle();

    expect(admin.jobs.single.isListingOpen, isTrue);
    final manage = find.byTooltip('Manage Clerk intake');
    await _reveal(tester, manage);
    await tester.tap(manage);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide Listing'));
    await tester.pumpAndSettle();
    expect(admin.jobs.single.visibility, ListingVisibility.hidden);
    expect(admin.jobs.single.isListingOpen, isFalse);
  });

  testWidgets('KYC queue masks Aadhaar and sends a required review reason', (
    tester,
  ) async {
    final admin = _AdminProvider();
    addTearDown(admin.dispose);
    await tester.pumpWidget(_app(admin, const AdminPanelScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('•••• •••• 9012'), findsOneWidget);
    expect(find.text('123456789012'), findsNothing);
    await tester.tap(find.text('Asha Das'));
    await tester.pumpAndSettle();
    expect(find.text('Verification Review'), findsOneWidget);
    final request = find.text('Request Update');
    await _reveal(tester, request);
    await tester.tap(request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send Reason'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a reason'), findsOneWidget);
    await tester.enterText(
      _field('Reason shown to the user'),
      'Please upload a clearer photo.',
    );
    await tester.tap(find.text('Send Reason'));
    await tester.pumpAndSettle();
    expect(admin.allUsers.single.kycNote, 'Please upload a clearer photo.');
  });

  test('Government deadlines are inclusive through the India closing date', () {
    final job = JobModel.fromMap({
      'isGovt': true,
      'deadline': '11 Dec 2026',
    }, 'govt_legacy_deadline');
    expect(
      job.listingStatusAt(DateTime.utc(2026, 12, 11, 18, 29)),
      ListingStatus.closingSoon,
    );
    expect(
      job.listingStatusAt(DateTime.utc(2026, 12, 11, 18, 30)),
      ListingStatus.closed,
    );
  });
}

class _AdminProvider extends JobProvider {
  @override
  bool get isAdmin => true;

  @override
  final allUsers = [
    UserModel(
      id: 'asha',
      firstName: 'Asha',
      lastName: 'Das',
      aadhaarNumber: '123456789012',
      kycStatus: 'pending',
    ),
  ];

  @override
  Future<void> loadAdminDashboardData() async {}

  @override
  Future<bool> updateUserKycStatus(
    String uid,
    String newStatus, {
    String? note,
  }) async {
    allUsers[0] = allUsers[0].copyWith(kycStatus: newStatus, kycNote: note);
    notifyListeners();
    return true;
  }
}
