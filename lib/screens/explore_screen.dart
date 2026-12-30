import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../providers/govt_alerts_provider.dart';
import '../providers/job_provider.dart';
import '../widgets/job_card.dart';
import '../widgets/motion.dart';
import '../widgets/page_chrome.dart';
import 'govt_alert_settings_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static const _sections = [
    (label: 'All', value: 'All'),
    (label: 'Government Jobs', value: 'Govt Jobs'),
    (label: 'Private Jobs', value: 'Private Jobs'),
    (label: 'Work', value: 'Freelance'),
  ];

  static const _privateSubTypes = [
    'All',
    'Full Time',
    'Part Time',
    'Local Jobs',
    'Both',
  ];

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    if (_search.text != provider.searchQuery) {
      _search.value = TextEditingValue(
        text: provider.searchQuery,
        selection: TextSelection.collapsed(offset: provider.searchQuery.length),
      );
    }

    final jobs = provider.filteredJobs;
    return Scaffold(
      backgroundColor: Colors.white,
      body: DohivePageSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: DohivePageHeading(
                title: 'Explore Jobs & Work',
                subtitle: 'Find the right opportunity for you.',
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: CupertinoSearchTextField(
                controller: _search,
                onChanged: provider.setSearchQuery,
                placeholder: 'Search jobs, skills or companies...',
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                backgroundColor: Colors.white,
                borderRadius: BorderRadius.circular(30),
                prefixInsets: const EdgeInsets.only(left: 14),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(spacing: 8, children: [
                for (final section in _sections)
                  DohiveFilterPill(
                    label: section.label,
                    selected: provider.selectedCategory == section.value,
                    onTap: () => provider.browseCategory(section.value),
                  ),
              ]),
            ),
            if (provider.selectedCategory == 'Govt Jobs')
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: DohiveSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: DohiveTheme.mintSoft,
                      child: Icon(Icons.notifications_none, color: DohiveTheme.primaryTeal)),
                    title: Text(context.watch<GovtAlertsProvider>().enabled
                      ? 'Manage Government Exam Updates' : 'Get Government Exam Updates',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right, color: DohiveTheme.primaryTeal),
                    onTap: () => Navigator.of(context).push(CupertinoPageRoute(
                      builder: (_) => const GovtAlertSettingsScreen(),
                    )),
                  ),
                ),
              ),
            if (provider.selectedCategory == 'Private Jobs')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(spacing: 7, children: [
                    for (final sub in _privateSubTypes)
                      DohiveFilterPill(label: sub, selected: provider.selectedPrivateSubFilter == sub,
                        onTap: () => provider.setPrivateSubFilter(sub)),
                  ]),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Row(children: [
                const Expanded(child: Text('Available opportunities', style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF172322)))),
                RollingNumber(value: jobs.length, style: const TextStyle(
                  color: DohiveTheme.primaryTeal, fontSize: 15, fontWeight: FontWeight.w800)),
              ]),
            ),
            Expanded(
              child: provider.isLoading && jobs.isEmpty
                ? const Center(child: CupertinoActivityIndicator())
                : jobs.isEmpty
                  ? DohiveEmptyState(icon: CupertinoIcons.search, title: 'No opportunities found',
                    message: 'Try adjusting your search or section filter.',
                    action: TextButton(onPressed: () {
                      provider.setSearchQuery('');
                      provider.browseCategory('All');
                    }, child: const Text('Clear filters')))
                  : ListView.builder(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                    itemCount: jobs.length,
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      return StaggeredEntrance(key: ValueKey(job.id), index: index, child: JobCard(job: job));
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}