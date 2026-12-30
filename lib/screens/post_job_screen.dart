import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../models/job_model.dart';
import '../providers/job_provider.dart';
import '../services/maps_service.dart';
import '../utils/profile_gate.dart';
import '../widgets/motion.dart';
import 'job_detail_screen.dart';
import 'location_picker_screen.dart';

enum PostMode { work, hire }

Future<void> openPostWork(BuildContext context) async {
  final allowed = await ensureProfileCompleted(context);
  if (!allowed || !context.mounted) return;
  final navigator = Navigator.of(context);
  final posted = await navigator.push<JobModel>(
    PageRouteBuilder<JobModel>(
      fullscreenDialog: true,
      transitionDuration: motionDuration(context, 320),
      reverseTransitionDuration: motionDuration(context, 240),
      pageBuilder: (_, _, _) => const PostJobScreen(),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          alignment: Alignment.bottomRight,
          scale: Tween<double>(begin: .90, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      ),
    ),
  );
  if (posted == null || !context.mounted) return;
  await navigator.push<void>(
    CupertinoPageRoute(builder: (_) => JobDetailScreen(job: posted)),
  );
}

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key});

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  PostMode _mode = PostMode.work;

  // Shared controllers
  final _titleController = TextEditingController();
  final _companyController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _responsibilitiesController = TextEditingController();

  // Google Maps exact coordinates, circular radius & inline typing suggestions
  double? _selectedLat;
  double? _selectedLng;
  double _visibilityRadiusKm = 10.0;
  bool _isNationwide = false;
  Timer? _locationDebounce;
  List<PlaceSuggestion> _locationSuggestions = [];
  bool _isSearchingLocation = false;

  // Work-mode specific state (posts to Freelance section)
  String _workCategory = 'Home Repair';
  String _workPricePeriod = 'per task';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 30);

  // Voice description state
  bool _isRecording = false;
  bool _hasVoiceNote = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  bool _isPlayingVoice = false;

  // Uploaded images state (via real image_picker)
  final ImagePicker _imagePicker = ImagePicker();
  final List<String> _uploadedImages = [];
  final Map<String, Uint8List> _uploadedImageBytes = {};
  bool _isPosting = false;

  // Hire-mode specific state (posts to Private Jobs section)
  String _hireEngagementType =
      'Part Time'; // Part Time, Full Time, Both, Local Jobs
  String _hireWorkType = 'On-site'; // On-site, Remote, Hybrid
  String _hireSalaryPeriod = 'per month';
  String _hireExperience = '0 - 1 year';
  int _hireOpenings = 1;

  static const List<String> _workCategories = [
    'Home Repair',
    'Delivery & Errands',
    'Cleaning',
    'Design & Tech',
    'Tutoring',
    'Photography',
    'Event Help',
    'Other',
  ];

  static const List<String> _hireEngagementTypes = [
    'Part Time',
    'Full Time',
    'Both',
    'Local Jobs',
  ];

  static const List<String> _workTypes = ['On-site', 'Remote', 'Hybrid'];

  @override
  void dispose() {
    _recordTimer?.cancel();
    _locationDebounce?.cancel();
    _titleController.dispose();
    _companyController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _responsibilitiesController.dispose();
    super.dispose();
  }

  void _onLocationTyped(String value) {
    _locationDebounce?.cancel();
    _selectedLat = null;
    _selectedLng = null;

    if (value.trim().isEmpty) {
      setState(() {
        _locationSuggestions = [];
        _isSearchingLocation = false;
      });
      return;
    }

    _locationDebounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _isSearchingLocation = true);
      final results = await MapsService.autocompletePlaces(value);
      if (!mounted) return;
      setState(() {
        _locationSuggestions = results;
        _isSearchingLocation = false;
      });
    });
  }

  Future<void> _selectTypedLocationSuggestion(PlaceSuggestion item) async {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() {
      _locationController.text = item.description;
      _locationSuggestions = [];
    });

    final details = await MapsService.getPlaceDetails(item.placeId);
    if (!mounted) return;
    if (details != null) {
      setState(() {
        _locationController.text = details.address;
        _selectedLat = details.latitude;
        _selectedLng = details.longitude;
      });
    }
  }

  bool get _isRemotePost =>
      (_mode == PostMode.hire && _hireWorkType == 'Remote') ||
      _locationController.text.toLowerCase().contains('remote');

  Future<void> _openMapPicker() async {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    final result = await Navigator.push<PickedLocation>(
      context,
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => LocationPickerScreen(
          initialAddress: _locationController.text.trim(),
          initialLat: _selectedLat,
          initialLng: _selectedLng,
          enableRadiusSelector: !_isRemotePost,
          initialRadiusKm: _visibilityRadiusKm,
          initialNationwide: _isNationwide,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _locationController.text = result.address;
        _selectedLat = result.latitude;
        _selectedLng = result.longitude;
        if (!_isRemotePost) {
          _isNationwide = result.isNationwide;
          if (result.radiusKm != null) {
            _visibilityRadiusKm = result.radiusKm!;
          }
        }
        _locationSuggestions = [];
      });
    }
  }

  void _toggleRecording() {
    HapticFeedback.mediumImpact();
    if (_isRecording) {
      _recordTimer?.cancel();
      setState(() {
        _isRecording = false;
        _hasVoiceNote = true;
        if (_recordSeconds == 0) _recordSeconds = 1;
      });
    } else {
      _recordTimer?.cancel();
      setState(() {
        _isRecording = true;
        _hasVoiceNote = false;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _recordSeconds++);
      });
    }
  }

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _showImagePickerSheet() {
    HapticFeedback.lightImpact();
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Upload Task Images'),
        message: const Text(
          'Select photos from your device so workers understand the task.',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickImage(ImageSource.gallery);
            },
            child: const Text('Choose from Photo Library'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickImage(ImageSource.camera);
            },
            child: const Text('Take Photo with Camera'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          setState(() {
            _uploadedImages.add(file.path);
            _uploadedImageBytes[file.path] = bytes;
          });
        }
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  void _pickDate() {
    HapticFeedback.lightImpact();
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Container(
        height: 290,
        color: Colors.white,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  const Text(
                    'Select Date',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        color: DohiveTheme.primaryTeal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: _selectedDate,
                minimumDate: DateTime.now().subtract(const Duration(hours: 1)),
                maximumDate: DateTime.now().add(const Duration(days: 365)),
                onDateTimeChanged: (date) {
                  setState(() => _selectedDate = date);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickTime() {
    HapticFeedback.lightImpact();
    final initialDt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Container(
        height: 290,
        color: Colors.white,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  const Text(
                    'Select Time',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        color: DohiveTheme.primaryTeal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: initialDt,
                onDateTimeChanged: (dt) {
                  setState(() => _selectedTime = TimeOfDay.fromDateTime(dt));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _formattedSchedule {
    final dateStr = DateFormat('dd MMM yyyy').format(_selectedDate);
    final dt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final timeStr = DateFormat('hh:mm a').format(dt);
    return '$dateStr • $timeStr';
  }

  void _showPostError(String title, String message) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(message),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _submitPost() async {
    if (_isPosting) return;
    final title = _titleController.text.trim();
    final company = _companyController.text.trim();
    final price = _priceController.text.trim();
    final location = _locationController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty || price.isEmpty || location.isEmpty) {
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Missing Details'),
          content: Text(
            _mode == PostMode.work
                ? 'Please enter a Work Title, Location, and Your Price.'
                : 'Please enter a Job Title, Location, and Salary/Pay.',
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (_mode == PostMode.work && description.isEmpty && !_hasVoiceNote) {
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Describe the Work'),
          content: const Text(
            'Please describe the task using Text or record a Voice Note.',
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isPosting = true);
    // If user typed location manually without selecting from autocomplete/map, try geocoding silently
    if (_selectedLat == null &&
        _selectedLng == null &&
        !location.toLowerCase().contains('remote')) {
      final geocoded = await MapsService.geocodeAddress(location);
      if (geocoded != null) {
        _selectedLat = geocoded.latitude;
        _selectedLng = geocoded.longitude;
      }
    }

    if (!mounted) return;
    final provider = Provider.of<JobProvider>(context, listen: false);
    final formattedSalary = price.startsWith('₹') ? price : '₹$price';

    late final JobModel newJob;

    if (_mode == PostMode.work) {
      final isRemote = location.toLowerCase().contains('remote');
      final effectiveNationwide = isRemote || _isNationwide;
      final tags = <String>[
        'Freelance',
        _workCategory,
        effectiveNationwide
            ? 'Nationwide'
            : 'Within ${_visibilityRadiusKm.round()} km',
        if (_hasVoiceNote) 'Voice Note',
        if (_uploadedImages.isNotEmpty) '${_uploadedImages.length} Photos',
      ];
      newJob = JobModel(
        id: 'work_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        company: company.isEmpty ? provider.currentUser.name : company,
        companyCategory: 'Work Posted • $_workCategory',
        location: location,
        latitude: _selectedLat,
        longitude: _selectedLng,
        visibilityRadiusKm: effectiveNationwide ? null : _visibilityRadiusKm,
        isNationwide: effectiveNationwide,
        salary: formattedSalary,
        salaryPeriod: _workPricePeriod,
        category: 'Freelance',
        workCategory: _workCategory,
        workType: isRemote ? 'Remote' : 'On-site',
        employmentType: 'Freelance',
        scheduledDateTime: _formattedSchedule,
        hasVoiceNote: _hasVoiceNote,
        voiceDuration: _hasVoiceNote ? _formatDuration(_recordSeconds) : null,
        attachmentImages: List<String>.from(_uploadedImages),
        isVerified: true,
        tags: tags,
        overview: description.isNotEmpty
            ? description
            : 'Voice description attached (${_formatDuration(_recordSeconds)}). Scheduled for $_formattedSchedule.',
        experience: 'Open to workers',
        qualification: 'Verified Dohive profile',
        openings: 1,
        responsibilities: [
          'Complete the task on $_formattedSchedule',
          if (_hasVoiceNote)
            'Listen to attached voice instructions (${_formatDuration(_recordSeconds)})',
          'Ask the poster to mark the work completed in DoHive',
        ],
        perks: const [],
        deadline: DateFormat('dd MMM yyyy').format(_selectedDate),
        postedAgo: 'Just now',
        postedByUserId: provider.currentUser.id,
        posterPhone: provider.currentUser.mobileNumber,
      );
    } else {
      final isRemote = _hireWorkType == 'Remote';
      final effectiveNationwide = isRemote || _isNationwide;
      final tags = <String>[
        'Private Job',
        _hireEngagementType,
        _hireWorkType,
        effectiveNationwide
            ? 'Nationwide'
            : 'Within ${_visibilityRadiusKm.round()} km',
      ];
      newJob = JobModel(
        id: 'hire_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        company: company.isEmpty ? 'Hiring Partner' : company,
        companyCategory: 'Private Job • $_hireEngagementType',
        location: location,
        latitude: _selectedLat,
        longitude: _selectedLng,
        visibilityRadiusKm: effectiveNationwide ? null : _visibilityRadiusKm,
        isNationwide: effectiveNationwide,
        salary: formattedSalary,
        salaryPeriod: _hireSalaryPeriod,
        category: 'Private Jobs',
        subType: _hireEngagementType,
        workType: _hireWorkType,
        employmentType: _hireEngagementType,
        isVerified: true,
        tags: tags,
        overview: description.isEmpty
            ? 'Hiring for $_hireEngagementType role ($_hireWorkType). Reliable candidates ready to start can apply directly.'
            : description,
        experience: _hireExperience,
        qualification: 'Open to eligible candidates',
        openings: _hireOpenings,
        responsibilities: _responsibilitiesController.text.trim().isNotEmpty
            ? _responsibilitiesController.text
                  .split('\n')
                  .where((s) => s.trim().isNotEmpty)
                  .toList()
            : [
                'Perform daily $_hireEngagementType responsibilities',
                'Report progress cleanly to team lead',
                'Maintain punctuality and quality standards',
              ],
        perks: [
          'Timely Salary Payout',
          'Growth Opportunities',
          'Verified Employer',
        ],
        deadline: 'Open',
        postedAgo: 'Just now',
        postedByUserId: provider.currentUser.id,
        posterPhone: provider.currentUser.mobileNumber,
      );
    }

    HapticFeedback.heavyImpact();
    final ok = await provider.postNewJob(
      newJob,
      attachmentBytesByPath: _uploadedImageBytes,
    );
    if (!mounted) return;
    setState(() => _isPosting = false);

    if (!ok) {
      _showPostError(
        'Upload Failed',
        provider.lastErrorMessage ?? 'Failed to upload photos or save post to Firebase. Please check your connection and try again.',
      );
      return;
    }

    if (mounted) {
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(_mode == PostMode.work ? 'Work Posted' : 'Job Posted'),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              'Open your listing to check its details and manage it.',
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(
                  context,
                  provider.findJobById(newJob.id) ?? newJob,
                );
              },
              child: const Text('Manage Post'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DohiveTheme.background,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        middle: Text(
          _mode == PostMode.work ? 'Post Work' : 'Post a Private Job',
          style: DohiveTheme.headingSmall.copyWith(fontSize: 16),
        ),
        trailing: GestureDetector(
          onTap: _isPosting ? null : _submitPost,
          child: Text(
            _isPosting ? 'Posting…' : 'Post',
            style: TextStyle(
              color: DohiveTheme.coral,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── ONLY TWO OPTIONS: Work or Hire ──────────────────────────
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildModeTab(
                        mode: PostMode.work,
                        icon: CupertinoIcons.hammer_fill,
                        title: 'Task',
                        subtitle: 'One-off or freelance work',
                      ),
                    ),
                    Expanded(
                      child: _buildModeTab(
                        mode: PostMode.hire,
                        icon: CupertinoIcons.briefcase_fill,
                        title: 'Private Job',
                        subtitle: 'Hire for an ongoing role',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              if (_mode == PostMode.work)
                _buildWorkForm()
              else
                _buildHireForm(),

              const SizedBox(height: 26),

              ProgressAction(
                label: _mode == PostMode.work
                    ? 'Post Work'
                    : 'Post Private Job',
                busy: _isPosting,
                onPressed: _submitPost,
                color: DohiveTheme.coral,
              ),

              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeTab({
    required PostMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _mode == mode;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _mode = mode);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? DohiveTheme.primaryTeal
                  : DohiveTheme.textSecondary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? DohiveTheme.textPrimary
                          : DohiveTheme.textSecondary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? DohiveTheme.primaryTeal
                          : DohiveTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationPickerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Select Location *'),
        CupertinoTextField(
          controller: _locationController,
          placeholder: 'Type street, area, city or pick on map...',
          onChanged: _onLocationTyped,
          prefix: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Icon(
              CupertinoIcons.location_solid,
              size: 17,
              color: _selectedLat != null
                  ? DohiveTheme.primaryTeal
                  : DohiveTheme.textMuted,
            ),
          ),
          suffix: _isSearchingLocation
              ? const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: CupertinoActivityIndicator(radius: 9),
                )
              : null,
          padding: const EdgeInsets.all(14),
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          placeholderStyle: TextStyle(
            fontSize: 13,
            color: DohiveTheme.textMuted,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _selectedLat != null
                  ? DohiveTheme.primaryTeal
                  : const Color(0xFFE2E8F0),
            ),
          ),
        ),

        // Inline Google Places autocomplete suggestions as user types
        if (_locationSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DohiveTheme.borderSubtle),
              boxShadow: DohiveTheme.cardShadow,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _locationSuggestions.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 40,
                color: Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, index) {
                final item = _locationSuggestions[index];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    CupertinoIcons.location_solid,
                    size: 16,
                    color: DohiveTheme.primaryTeal,
                  ),
                  title: Text(
                    item.mainText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: item.secondaryText.isNotEmpty
                      ? Text(
                          item.secondaryText,
                          style: TextStyle(
                            fontSize: 11,
                            color: DohiveTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  onTap: () => _selectTypedLocationSuggestion(item),
                );
              },
            ),
          ),

        const SizedBox(height: 8),

        // Pick on Map + Circular Visibility Radius button
        GestureDetector(
          onTap: _openMapPicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: DohiveTheme.mintSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DohiveTheme.mintBorder),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.map_pin_ellipse,
                  size: 19,
                  color: DohiveTheme.primaryTeal,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedLat != null && _selectedLng != null
                            ? 'Pinned on Map (${_selectedLat!.toStringAsFixed(4)}, ${_selectedLng!.toStringAsFixed(4)})'
                            : 'Open Map & Set Circular Radius',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: DohiveTheme.primaryTealDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isRemotePost
                            ? 'Remote posts are automatically visible Nationwide'
                            : (_isNationwide
                                  ? 'Visibility: Nationwide • Tap map to adjust'
                                  : 'Visibility: Within ${_visibilityRadiusKm.round()} km radius • Tap map to adjust'),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: DohiveTheme.primaryTeal,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: DohiveTheme.primaryTeal,
                ),
              ],
            ),
          ),
        ),

        if (!_isRemotePost) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                ...[5.0, 10.0, 25.0, 50.0].map((km) {
                  final isSel =
                      !_isNationwide &&
                      _visibilityRadiusKm.round() == km.round();
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isNationwide = false;
                        _visibilityRadiusKm = km;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isSel ? DohiveTheme.primaryTeal : Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isSel
                              ? DohiveTheme.primaryTeal
                              : DohiveTheme.borderSubtle,
                        ),
                      ),
                      child: Text(
                        '${km.round()} km',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSel ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isNationwide = true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _isNationwide
                          ? const Color(0xFF4338CA)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _isNationwide
                            ? const Color(0xFF4338CA)
                            : DohiveTheme.borderSubtle,
                      ),
                    ),
                    child: Text(
                      'Nationwide',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isNationwide
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWorkForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Work Title *'),
        _buildAppleInput(
          controller: _titleController,
          placeholder: 'e.g., Fix kitchen sink, Deliver parcel, Design logo...',
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Select Category of Work'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _workCategories.map((cat) {
              final isSel = _workCategory == cat;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _workCategory = cat);
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? DohiveTheme.primaryTeal : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSel
                          ? DohiveTheme.primaryTeal
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      color: isSel ? Colors.white : const Color(0xFF334155),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        _buildLocationPickerSection(),

        const SizedBox(height: 16),

        _buildFieldLabel('Describe the Task (Voice or Text) *'),
        _buildAppleInput(
          controller: _descriptionController,
          placeholder:
              'Type what needs to be done, tools required, instructions...',
          maxLines: 3,
        ),
        const SizedBox(height: 10),
        _buildVoiceRecorderCard(),

        const SizedBox(height: 16),

        _buildFieldLabel('Upload Images'),
        _buildImageUploaderSection(),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Your Price (₹) *'),
                  _buildAppleInput(
                    controller: _priceController,
                    placeholder: 'e.g. 800 or 2500',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Rate'),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _workPricePeriod,
                        isExpanded: true,
                        items: ['per task', 'per hour', 'per day']
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(
                                  p,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null)
                            setState(() => _workPricePeriod = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Date & Time'),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.calendar,
                        size: 18,
                        color: DohiveTheme.primaryTeal,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          DateFormat('dd MMM yyyy').format(_selectedDate),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: _pickTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.clock,
                        size: 18,
                        color: DohiveTheme.primaryTeal,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          DateFormat('hh:mm a').format(
                            DateTime(
                              _selectedDate.year,
                              _selectedDate.month,
                              _selectedDate.day,
                              _selectedTime.hour,
                              _selectedTime.minute,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVoiceRecorderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _isRecording ? DohiveTheme.coralSoft : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isRecording ? DohiveTheme.coral : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggleRecording,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isRecording
                    ? DohiveTheme.coral
                    : DohiveTheme.primaryTeal,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isRecording
                    ? CupertinoIcons.stop_fill
                    : CupertinoIcons.mic_fill,
                color: Colors.white,
                size: 19,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _isRecording
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recording voice note... ${_formatDuration(_recordSeconds)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: DohiveTheme.coral,
                        ),
                      ),
                      const Text(
                        'Tap stop button when finished',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  )
                : _hasVoiceNote
                ? Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _isPlayingVoice = !_isPlayingVoice);
                        },
                        child: Icon(
                          _isPlayingVoice
                              ? CupertinoIcons.pause_circle_fill
                              : CupertinoIcons.play_circle_fill,
                          color: DohiveTheme.primaryTeal,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Voice description attached • ${_formatDuration(_recordSeconds)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              _isPlayingVoice
                                  ? 'Playing preview...'
                                  : 'Tap play to preview',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _hasVoiceNote = false;
                          _isPlayingVoice = false;
                          _recordSeconds = 0;
                        }),
                        child: const Icon(
                          CupertinoIcons.trash,
                          size: 18,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Record a Voice Description',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Tap mic to explain the task in your own voice',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageUploaderSection() {
    return SizedBox(
      height: 88,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          GestureDetector(
            onTap: _showImagePickerSheet,
            child: Container(
              width: 88,
              height: 88,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: DohiveTheme.mintSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: DohiveTheme.primaryTeal.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    CupertinoIcons.camera_fill,
                    color: DohiveTheme.primaryTeal,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add Photo',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: DohiveTheme.primaryTeal,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ..._uploadedImages.asMap().entries.map((entry) {
            final idx = entry.key;
            final path = entry.value;
            return Stack(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: DohiveTheme.borderSubtle),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: _uploadedImageBytes[path] != null
                        ? Image.memory(
                            _uploadedImageBytes[path]!,
                            fit: BoxFit.cover,
                          )
                        : (kIsWeb || path.startsWith('http')
                              ? Image.network(path, fit: BoxFit.cover)
                              : Image.file(File(path), fit: BoxFit.cover)),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 14,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        final removed = _uploadedImages.removeAt(idx);
                        _uploadedImageBytes.remove(removed);
                      });
                    },
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.xmark,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHireForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Job Title *'),
        _buildAppleInput(
          controller: _titleController,
          placeholder:
              'e.g., Store Cashier, Sales Executive, Delivery Staff...',
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Company / Shop / Organization Name'),
        _buildAppleInput(
          controller: _companyController,
          placeholder: 'e.g., QuickShop Retail / Studio Craft',
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Job Type (Part Time / Full Time / Both / Local)'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _hireEngagementTypes.map((et) {
              final isSel = _hireEngagementType == et;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _hireEngagementType = et);
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? DohiveTheme.primaryTeal : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSel
                          ? DohiveTheme.primaryTeal
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    et,
                    style: TextStyle(
                      color: isSel ? Colors.white : const Color(0xFF334155),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Work Mode'),
        Row(
          children: _workTypes.map((wt) {
            final isSel = _hireWorkType == wt;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _hireWorkType = wt);
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSel ? DohiveTheme.primaryTeal : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSel
                        ? DohiveTheme.primaryTeal
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Text(
                  wt,
                  style: TextStyle(
                    color: isSel ? Colors.white : const Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        _buildLocationPickerSection(),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Salary / Pay (₹) *'),
                  _buildAppleInput(
                    controller: _priceController,
                    placeholder: 'e.g. 18000 or 28000',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Pay Period'),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _hireSalaryPeriod,
                        isExpanded: true,
                        items: ['per month', 'per day', 'per hour']
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(
                                  p,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null)
                            setState(() => _hireSalaryPeriod = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Experience'),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _hireExperience,
                        isExpanded: true,
                        items:
                            [
                                  'Fresher welcome',
                                  '0 - 1 year',
                                  '1 - 3 years',
                                  '3+ years',
                                ]
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      e,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) {
                          if (val != null)
                            setState(() => _hireExperience = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Openings'),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _hireOpenings,
                        isExpanded: true,
                        items: [1, 2, 5, 10, 25]
                            .map(
                              (o) => DropdownMenuItem(
                                value: o,
                                child: Text(
                                  '$o opening${o > 1 ? 's' : ''}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _hireOpenings = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Job Overview & Requirements'),
        _buildAppleInput(
          controller: _descriptionController,
          placeholder:
              'Describe shift timings, skills needed, and role expectations...',
          maxLines: 3,
        ),

        const SizedBox(height: 16),

        _buildFieldLabel('Key Responsibilities (1 per line)'),
        _buildAppleInput(
          controller: _responsibilitiesController,
          placeholder: '• Manage daily operations\n• Coordinate with customers',
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1E293B),
        ),
      ),
    );
  }

  Widget _buildAppleInput({
    required TextEditingController controller,
    required String placeholder,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      maxLines: maxLines,
      keyboardType: keyboardType,
      padding: const EdgeInsets.all(14),
      style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
      placeholderStyle: TextStyle(fontSize: 13, color: DohiveTheme.textMuted),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
    );
  }
}
