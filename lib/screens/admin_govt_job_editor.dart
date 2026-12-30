import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/job_model.dart';
import '../providers/job_provider.dart';
import '../services/govt_alert_service.dart';
import 'job_detail_screen.dart';

class AdminGovtJobEditor extends StatefulWidget {
  const AdminGovtJobEditor({super.key, this.existing});

  final JobModel? existing;

  @override
  State<AdminGovtJobEditor> createState() => _AdminGovtJobEditorState();
}

class _AdminGovtJobEditorState extends State<AdminGovtJobEditor> {
  final _form = GlobalKey<FormState>();
  late final _id =
      widget.existing?.id ?? GovtAlertService.instance.newGovtJobId();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _department = TextEditingController(
    text: widget.existing?.company,
  );
  late final _location = TextEditingController(
    text: widget.existing?.location ?? 'All India',
  );
  late final _pay = TextEditingController(text: widget.existing?.salary);
  late final _link = TextEditingController(text: widget.existing?.applyUrl);
  late final _qualification = TextEditingController(
    text: widget.existing?.qualification,
  );
  late final _openings = TextEditingController(
    text: (widget.existing?.openings ?? 1).toString(),
  );
  late final _details = TextEditingController(text: widget.existing?.overview);
  late String _payPeriod = widget.existing?.salaryPeriod ?? 'per month';
  late DateTime? _deadline = widget.existing?.governmentDeadline;
  JobModel? _preview;
  bool _saving = false;

  @override
  void dispose() {
    for (final field in [
      _title,
      _department,
      _location,
      _pay,
      _link,
      _qualification,
      _openings,
      _details,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Uri? _applicationUri(String value) {
    final trimmed = value.trim();
    final uri = Uri.tryParse(
      trimmed.contains('://') ? trimmed : 'https://$trimmed',
    );
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  void _review() {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final rawPay = _pay.text.trim();
    final date = _deadline;
    final draft = JobModel.fromMap({
      ...?widget.existing?.toMap(),
      'title': _title.text.trim(),
      'company': _department.text.trim(),
      'companyCategory': 'Govt. Department • Official Notification',
      'category': 'Govt Jobs',
      'location': _location.text.trim().isEmpty
          ? 'All India'
          : _location.text.trim(),
      'salary': rawPay.startsWith('₹') ? rawPay : '₹$rawPay',
      'salaryPeriod': _payPeriod,
      'isGovt': true,
      'isAdminPosted': true,
      'isNationwide': true,
      'isVerified': true,
      'postedByUserId': 'admin',
      'applyUrl': _applicationUri(_link.text).toString(),
      'qualification': _qualification.text.trim(),
      'openings': int.parse(_openings.text),
      'overview': _details.text.trim(),
      'deadlineDate': date == null
          ? null
          : DateFormat('yyyy-MM-dd', 'en_US').format(date),
      'deadline': date == null
          ? 'See official notice'
          : DateFormat('d MMM yyyy', 'en_US').format(date),
      'tags': const ['Govt Job', 'Admin Verified', 'Official Portal'],
    }, _id);
    if (widget.existing == null && !draft.isListingOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a deadline that has not passed.')),
      );
      return;
    }
    setState(() => _preview = draft);
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final initial = _deadline == null || _deadline!.isBefore(today)
        ? today
        : _deadline!;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(initial.year + 5, 12, 31),
    );
    if (picked != null && mounted) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    final draft = _preview;
    if (_saving || draft == null) return;
    final provider = context.read<JobProvider>();
    setState(() => _saving = true);
    final saved = widget.existing == null
        ? await provider.postNewJob(draft)
        : await provider.editGovernmentJob(draft);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.lastErrorMessage ?? 'Couldn’t save the opening.',
          ),
        ),
      );
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboard,
    int lines = 1,
    String? Function(String?)? validate,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        keyboardType: keyboard,
        maxLines: lines,
        validator:
            validate ??
            (value) => required && (value?.trim().isEmpty ?? true)
                ? 'Enter $label'
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = _preview;
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          draft != null
              ? 'Preview Opening'
              : editing
              ? 'Edit Government Job'
              : 'New Government Job',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: draft == null
                ? Form(
                    key: _form,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          'Job details',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _field(_title, 'Job title', required: true),
                        _field(_department, 'Department', required: true),
                        _field(_location, 'Location'),
                        _field(_pay, 'Pay', required: true),
                        DropdownButtonFormField<String>(
                          initialValue: _payPeriod,
                          decoration: const InputDecoration(
                            labelText: 'Pay period',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              {
                                    _payPeriod,
                                    'per month',
                                    'per year',
                                    'per day',
                                    'per hour',
                                  }
                                  .map(
                                    (period) => DropdownMenuItem(
                                      value: period,
                                      child: Text(period),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (period) {
                            if (period != null) {
                              setState(() => _payPeriod = period);
                            }
                          },
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Eligibility',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _field(_qualification, 'Qualification'),
                        _field(
                          _openings,
                          'Number of openings',
                          keyboard: TextInputType.number,
                          validate: (value) =>
                              (int.tryParse(value ?? '') ?? 0) > 0
                              ? null
                              : 'Enter at least one opening',
                        ),
                        _field(
                          _details,
                          'Overview and eligibility details',
                          lines: 4,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Application',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _link,
                          'Official application link',
                          keyboard: TextInputType.url,
                          validate: (value) =>
                              _applicationUri(value ?? '') == null
                              ? 'Enter a valid HTTPS link'
                              : null,
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_outlined),
                          title: const Text('Application deadline'),
                          subtitle: Text(
                            _deadline == null
                                ? 'See official notice'
                                : DateFormat(
                                    'd MMM yyyy',
                                    'en_US',
                                  ).format(_deadline!),
                          ),
                          onTap: _pickDeadline,
                          trailing: _deadline == null
                              ? const Icon(Icons.chevron_right)
                              : IconButton(
                                  tooltip: 'Clear deadline',
                                  icon: const Icon(Icons.clear),
                                  onPressed: () =>
                                      setState(() => _deadline = null),
                                ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _review,
                          child: const Text('Preview Opening'),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        draft.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(draft.company),
                      const SizedBox(height: 12),
                      _previewRow('Location', draft.location),
                      _previewRow(
                        'Pay',
                        '${draft.salary} ${draft.salaryPeriod}',
                      ),
                      _previewRow('Qualification', draft.qualification),
                      _previewRow('Openings', '${draft.openings}'),
                      _previewRow('Deadline', draft.deadline),
                      _previewRow('Apply', draft.applyUrl ?? ''),
                      if (draft.overview.isNotEmpty)
                        _previewRow('Overview', draft.overview),
                      OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => JobDetailScreen(
                                    job: draft,
                                    preview: true,
                                  ),
                                ),
                              ),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('View Listing Preview'),
                      ),
                      const SizedBox(height: 16),
                      if (!editing)
                        const Text(
                          'DoHive will send an alert to users who opted in for government exam updates.',
                        ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving
                              ? 'Saving…'
                              : editing
                              ? 'Save Changes'
                              : 'Publish & Notify Subscribers',
                        ),
                      ),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _preview = null),
                        child: const Text('Back to Edit'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _previewRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(value.isEmpty ? '—' : value),
      ],
    ),
  );
}
