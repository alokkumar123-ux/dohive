import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/job_model.dart';
import '../models/work_interest.dart';
import '../providers/job_provider.dart';
import 'admin_govt_job_editor.dart';
import 'admin_kyc_review_screen.dart';

enum _AdminPage { verification, government, posts, admins }

enum _ListingAction { edit, close, hide, reopen, delete }

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _search = TextEditingController();
  final _busy = <String>{};
  _AdminPage _page = _AdminPage.verification;
  String _verificationFilter = 'pending';
  String _postFilter = 'All';
  ListingStatus? _governmentFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<JobProvider>().isAdmin) _refresh();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      context.read<JobProvider>().loadAdminDashboardData();

  void _openPage(_AdminPage page) {
    if (_page == page) return;
    _search.clear();
    setState(() => _page = page);
  }

  bool _matches(Iterable<String> fields) {
    final query = _search.text.trim().toLowerCase();
    return query.isEmpty ||
        fields.any((field) => field.toLowerCase().contains(query));
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(String title, String text, String action) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(text),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _openEditor([JobModel? job]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AdminGovtJobEditor(existing: job)),
    );
    if (saved == true && mounted) {
      if (job == null) {
        setState(() {
          _governmentFilter = null;
          _search.clear();
        });
      }
      _message(
        job == null ? 'Government opening published.' : 'Opening updated.',
      );
    }
  }

  Future<void> _moderate(JobModel job, _ListingAction action) async {
    if (_busy.contains(job.id)) return;
    if (action == _ListingAction.edit) {
      await _openEditor(job);
      return;
    }
    if (action == _ListingAction.delete) {
      final confirmed = await _confirm(
        'Delete listing permanently?',
        '“${job.title}” will be removed from DoHive.',
        'Delete Permanently',
      );
      if (!confirmed || !mounted) return;
    }
    final provider = context.read<JobProvider>();
    setState(() => _busy.add(job.id));
    final status = switch (action) {
      _ListingAction.close => ListingVisibility.closed,
      _ListingAction.hide => ListingVisibility.hidden,
      _ => ListingVisibility.active,
    };
    final ok = action == _ListingAction.delete
        ? await provider.deleteJob(job.id)
        : await provider.moderateListing(job, status);
    if (!mounted) return;
    setState(() => _busy.remove(job.id));
    _message(
      ok
          ? switch (action) {
              _ListingAction.delete => 'Listing deleted.',
              _ListingAction.close => 'Listing closed.',
              _ListingAction.hide => 'Listing hidden.',
              _ => 'Listing reopened.',
            }
          : (action == _ListingAction.delete
                    ? null
                    : provider.lastErrorMessage) ??
                'Couldn’t update this listing. Refresh and try again.',
    );
  }

  Future<void> _addAdministrator() async {
    final form = GlobalKey<FormState>();
    var phone = '';
    var label = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Administrator'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Indian phone number',
                ),
                onChanged: (value) => phone = value,
                validator: (value) {
                  final digits = (value ?? '').replaceAll(
                    RegExp(r'[^0-9]'),
                    '',
                  );
                  return digits.length == 10 ||
                          (digits.length == 12 && digits.startsWith('91'))
                      ? null
                      : 'Enter an Indian mobile number';
                },
              ),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Name or label'),
                onChanged: (value) => label = value,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Add Admin'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await context.read<JobProvider>().addAdminPhone(
      phone,
      label: label,
    );
    if (mounted) {
      _message(ok ? 'Administrator added.' : 'Couldn’t add administrator.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobProvider>();
    if (!provider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: const Center(child: Text('Admin access required.')),
      );
    }
    final pending = provider.allUsers
        .where((user) => user.kycStatus == 'pending')
        .length;
    final govt = provider.jobs.where((job) => job.isGovt).toList();
    final posts = provider.jobs.where((job) => !job.isGovt).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.verified_user_outlined),
                      label: Text('$pending Pending KYC'),
                      onPressed: () {
                        _openPage(_AdminPage.verification);
                        setState(() => _verificationFilter = 'pending');
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.account_balance_outlined),
                      label: Text(
                        '${govt.where((job) => job.isListingOpen).length} Open Govt Jobs',
                      ),
                      onPressed: () {
                        _openPage(_AdminPage.government);
                        setState(() => _governmentFilter = ListingStatus.open);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (page, label) in [
                        (_AdminPage.verification, 'KYC'),
                        (_AdminPage.government, 'Govt Jobs'),
                        (_AdminPage.posts, 'Posts'),
                        (_AdminPage.admins, 'Admins'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _page == page,
                            onSelected: (_) => _openPage(page),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: switch (_page) {
                      _AdminPage.verification => 'Search name or phone',
                      _AdminPage.government => 'Search title or department',
                      _AdminPage.posts => 'Search title, poster, or location',
                      _AdminPage.admins => 'Search administrator',
                    },
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _search.clear()),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (provider.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(),
                  ),
                const SizedBox(height: 12),
                ...switch (_page) {
                  _AdminPage.verification => _verification(provider),
                  _AdminPage.government => _government(govt, provider),
                  _AdminPage.posts => _posts(posts, provider),
                  _AdminPage.admins => _administrators(provider),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _verification(JobProvider provider) {
    final users = provider.allUsers.where(
      (user) =>
          (_verificationFilter == 'all' ||
              user.kycStatus == _verificationFilter) &&
          _matches([user.name, user.mobileNumber, user.nameAsPerAadhaar]),
    );
    return [
      Wrap(
        spacing: 8,
        children: [
          for (final (label, value) in [
            ('Pending', 'pending'),
            ('Verified', 'verified'),
            ('Needs Update', 'rejected'),
            ('All Users', 'all'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: _verificationFilter == value,
              onSelected: (_) => setState(() => _verificationFilter = value),
            ),
        ],
      ),
      if (users.isEmpty) const ListTile(title: Text('No matching users')),
      for (final user in users)
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(user.name),
            subtitle: Text(
              '${user.kycStatus == 'rejected' ? 'Needs update' : user.kycStatus.replaceAll('_', ' ')} · ${maskAadhaar(user.aadhaarNumber)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final result = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => AdminKycReviewScreen(user: user),
                ),
              );
              if (result != null && mounted) _message(result);
            },
          ),
        ),
    ];
  }

  List<Widget> _government(List<JobModel> jobs, JobProvider provider) {
    final listings = jobs.where((job) {
      final status = job.listingStatus;
      return (_governmentFilter == null ||
              _governmentFilter == status ||
              (_governmentFilter == ListingStatus.open &&
                  status == ListingStatus.closingSoon)) &&
          _matches([job.title, job.company, job.location]);
    });
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add),
          label: const Text('New Government Job'),
        ),
      ),
      Wrap(
        spacing: 8,
        children: [
          for (final status in <ListingStatus?>[null, ...ListingStatus.values])
            ChoiceChip(
              label: Text(status?.label ?? 'All'),
              selected: _governmentFilter == status,
              onSelected: (_) => setState(() => _governmentFilter = status),
            ),
        ],
      ),
      if (listings.isEmpty)
        const ListTile(title: Text('No matching government openings')),
      for (final job in listings) _listingCard(job, provider),
    ];
  }

  List<Widget> _posts(List<JobModel> jobs, JobProvider provider) {
    final listings = jobs.where(
      (job) =>
          (_postFilter == 'All' || job.category == _postFilter) &&
          _matches([job.title, job.company, job.location]),
    );
    return [
      Wrap(
        spacing: 8,
        children: [
          for (final (label, category) in [
            ('All', 'All'),
            ('Work', 'Freelance'),
            ('Private Jobs', 'Private Jobs'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: _postFilter == category,
              onSelected: (_) => setState(() => _postFilter = category),
            ),
        ],
      ),
      if (listings.isEmpty) const ListTile(title: Text('No matching posts')),
      for (final job in listings) _listingCard(job, provider),
    ];
  }

  Widget _listingCard(JobModel job, JobProvider provider) {
    final workStatus = provider.workStatus(job.id);
    final assigned = job.isWorkPost && workStatus != WorkStatus.open;
    final info = [
      job.listingStatus.label,
      if (assigned) workStatus.label,
      if (job.isGovt && job.governmentDeadline != null)
        'Deadline ${job.deadline}',
    ].join(' · ');
    return Card(
      child: ListTile(
        title: Text(job.title),
        subtitle: Text('${job.company}\n$info', maxLines: 3),
        isThreeLine: true,
        trailing: _busy.contains(job.id)
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : PopupMenuButton<_ListingAction>(
                tooltip: 'Manage ${job.title}',
                onSelected: (action) => _moderate(job, action),
                itemBuilder: (context) => [
                  if (job.isGovt)
                    const PopupMenuItem(
                      value: _ListingAction.edit,
                      child: Text('Edit Opening'),
                    ),
                  if (job.isListingOpen)
                    const PopupMenuItem(
                      value: _ListingAction.close,
                      child: Text('Close Listing'),
                    ),
                  if (job.visibility != ListingVisibility.hidden)
                    const PopupMenuItem(
                      value: _ListingAction.hide,
                      child: Text('Hide Listing'),
                    ),
                  if (job.visibility != ListingVisibility.active)
                    const PopupMenuItem(
                      value: _ListingAction.reopen,
                      child: Text('Reopen Listing'),
                    ),
                  if (!assigned)
                    const PopupMenuItem(
                      value: _ListingAction.delete,
                      child: Text('Delete Permanently'),
                    ),
                ],
              ),
      ),
    );
  }

  List<Widget> _administrators(JobProvider provider) {
    final records = provider.adminNumbers.where(
      (record) => _matches([
        record['phoneNumber']?.toString() ?? '',
        record['label']?.toString() ?? '',
      ]),
    );
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: _addAdministrator,
          icon: const Icon(Icons.person_add_alt),
          label: const Text('Add Admin'),
        ),
      ),
      if (records.isEmpty)
        const ListTile(title: Text('No matching administrators')),
      for (final record in records)
        Card(
          child: ListTile(
            title: Text(record['label']?.toString() ?? 'Administrator'),
            subtitle: Text(record['phoneNumber']?.toString() ?? ''),
            trailing: IconButton(
              tooltip: 'Remove admin access',
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: () async {
                final ok = await _confirm(
                  'Remove admin access?',
                  'This account will lose admin permissions.',
                  'Remove Access',
                );
                final id = record['docId'];
                if (!ok || !mounted || id is! String) return;
                final removed = await provider.removeAdminPhone(id);
                if (mounted) {
                  _message(
                    removed
                        ? 'Admin access removed.'
                        : 'Couldn’t remove admin access.',
                  );
                }
              },
            ),
          ),
        ),
    ];
  }
}
