import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/job_model.dart';
import '../providers/govt_alerts_provider.dart';
import '../providers/job_provider.dart';
import '../services/maps_service.dart';
import '../widgets/category_chip.dart';
import '../widgets/job_card.dart';
import '../widgets/motion.dart';
import 'admin_panel_screen.dart';
import 'location_picker_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _featuredCategories = [
    (
      label: 'Govt Jobs',
      category: 'Govt Jobs',
      subType: 'All',
      icon: CategoryIconType.govt,
    ),
    (
      label: 'Private Jobs',
      category: 'Private Jobs',
      subType: 'All',
      icon: CategoryIconType.privateJob,
    ),
    (
      label: 'Local Jobs',
      category: 'Private Jobs',
      subType: 'Local Jobs',
      icon: CategoryIconType.local,
    ),
  ];
  static const _categories = [
    ..._featuredCategories,
    (
      label: 'Freelance',
      category: 'Freelance',
      subType: 'All',
      icon: CategoryIconType.freelance,
    ),
    (
      label: 'Part Time',
      category: 'Private Jobs',
      subType: 'Part Time',
      icon: CategoryIconType.partTime,
    ),
  ];
  String _query = '';

  void _browse(String category, {String subType = 'All'}) {
    FocusScope.of(context).unfocus();
    final provider = context.read<JobProvider>();
    provider.setSearchQuery(_query.trim());
    provider.browseCategory(category, subType: subType);
    provider.setTabIndex(1);
  }

  Future<void> _chooseLocation() async {
    final provider = context.read<JobProvider>();
    final user = provider.currentUser;
    final picked = await Navigator.of(context).push<PickedLocation>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => LocationPickerScreen(
          initialAddress: user.presentAddress,
          initialLat: user.latitude,
          initialLng: user.longitude,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await provider.updateViewerLocation(
      address: picked.address,
      latitude: picked.latitude,
      longitude: picked.longitude,
    );
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    final user = context.read<JobProvider>().currentUser;
    final selection = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Filter Jobs & Work')),
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: const Text('Search area'),
              subtitle: user.presentAddress.isEmpty
                  ? null
                  : Text(user.presentAddress),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(sheet, -1),
            ),
            for (final (index, item) in _categories.indexed)
              ListTile(
                title: Text(item.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(sheet, index),
              ),
          ],
        ),
      ),
    );
    if (selection == null || !mounted) return;
    if (selection == -1) {
      await _chooseLocation();
    } else {
      final item = _categories[selection];
      _browse(item.category, subType: item.subType);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobProvider>();
    final alerts = context.watch<GovtAlertsProvider?>();
    final hasActivity =
        provider.chatThreads.isNotEmpty ||
        (alerts?.notices.isNotEmpty ?? false);
    final recommendations =
        <String, JobModel>{
              for (final job in provider.nearbyWork) job.id: job,
              for (final job in provider.recommendedJobs) job.id: job,
            }.values
            .where((job) => provider.matchesJobSearch(job, _query))
            .take(12)
            .toList();

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEFF9F5), Color(0xFFFFFFFF)],
          stops: [0, 0.6],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              children: [
                Row(
                  children: [
                    const Expanded(child: _HomeBrand()),
                    if (provider.isAdmin)
                      IconButton(
                        tooltip: 'Admin panel',
                        icon: const Icon(Icons.admin_panel_settings_outlined),
                        onPressed: () => Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) => const AdminPanelScreen(),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            CupertinoIcons.bell,
                            size: 25,
                            color: Color(0xFF20302F),
                          ),
                          if (hasActivity)
                            const Positioned(
                              top: 0,
                              right: -1,
                              child: CircleAvatar(
                                radius: 4.5,
                                backgroundColor: Color(0xFFFF8060),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  child: TextField(
                    onChanged: (query) => setState(() => _query = query),
                    onSubmitted: (_) => _browse('All'),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF20302F),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search jobs, skills or companies...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5D6A69),
                      ),
                      prefixIcon: const Icon(Icons.search, size: 21),
                      suffixIcon: IconButton(
                        tooltip: 'Filters',
                        icon: const Icon(Icons.tune_rounded, size: 20),
                        onPressed: _showFilters,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      isDense: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Semantics(
                  button: true,
                  label: 'More opportunities, a brighter tomorrow. Let’s Go',
                  child: Material(
                    color: const Color(0xFFD5F4EA),
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: Ink.image(
                      image: const AssetImage(
                        'assets/home/opportunities-banner.png',
                      ),
                      fit: BoxFit.cover,
                      child: AspectRatio(
                        aspectRatio: 2,
                        child: InkWell(onTap: () => _browse('Freelance')),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  spacing: 8,
                  children: [
                    for (final item in _featuredCategories)
                      Expanded(
                        child: CategoryChip(
                          label: item.label,
                          iconType: item.icon,
                          isSelected: false,
                          onTap: () =>
                              _browse(item.category, subType: item.subType),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _query.trim().isEmpty
                            ? 'Recommended for you'
                            : 'Search results',
                        style: const TextStyle(
                          color: Color(0xFF172322),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.45,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _browse('All'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF005F57),
                      ),
                      child: const Text(
                        'See all',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (provider.isLoading && recommendations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CupertinoActivityIndicator()),
                  )
                else if (recommendations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(3, 4, 3, 12),
                    child: Text(
                      _query.trim().isEmpty
                          ? 'No open listings yet.'
                          : 'No listings match your search.',
                    ),
                  )
                else
                  for (final (index, job) in recommendations.indexed)
                    StaggeredEntrance(
                      key: ValueKey(job.id),
                      index: index,
                      child: JobCard(job: job, compact: true),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeBrand extends StatelessWidget {
  const _HomeBrand();

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF075B53);
    const wordmarkStyle = TextStyle(
      fontFamily: 'DohiveWordmark',
      color: teal,
      fontSize: 36,
      fontWeight: FontWeight.w900,
      height: 1.05,
      letterSpacing: -1.1,
    );
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: 'Dohive',
            excludeSemantics: true,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, progress, child) => Opacity(
                opacity: progress,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - progress)),
                  child: Transform.scale(
                    alignment: Alignment.centerLeft,
                    scale: 0.92 + 0.08 * progress,
                    child: child,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Doh', style: wordmarkStyle),
                      Stack(
                        alignment: Alignment.topCenter,
                        clipBehavior: Clip.none,
                        children: [
                          const Text('i', style: wordmarkStyle),
                          Positioned(
                            top: -5,
                            child: Transform.rotate(
                              angle: -0.65,
                              child: Container(
                                width: 13,
                                height: 6,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: const Color(0xFFFF8060),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Text('ve', style: wordmarkStyle),
                      const Padding(
                        padding: EdgeInsets.only(left: 2, bottom: 20),
                        child: CircleAvatar(radius: 3.1, backgroundColor: teal),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Jobs. Gigs. A Brighter You.',
            style: TextStyle(color: Color(0xFF204E49), fontSize: 12),
          ),
        ],
      ),
    );
  }
}
