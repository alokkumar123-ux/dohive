import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../services/maps_service.dart';
import 'location_picker_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _aadhaarNoController = TextEditingController();
  final _aadhaarNameController = TextEditingController();
  final _bioController = TextEditingController();

  DateTime? _selectedDob;
  String _aadhaarImagePath = '';
  Uint8List? _aadhaarImageBytes;
  double? _addressLat;
  double? _addressLng;
  bool _isSaving = false;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = Provider.of<JobProvider>(context, listen: false).currentUser;
    _firstNameController.text = user.firstName;
    _middleNameController.text = user.middleName;
    _lastNameController.text = user.lastName;
    _mobileController.text = user.mobileNumber;
    _addressController.text = user.presentAddress;
    _aadhaarNoController.text = user.aadhaarNumber;
    _aadhaarNameController.text = user.nameAsPerAadhaar;
    _aadhaarImagePath = user.aadhaarImageUrl;
    if (user.bio.isNotEmpty &&
        !user.bio.startsWith('Complete your profile')) {
      _bioController.text = user.bio;
    }
    if (user.dob.isNotEmpty) {
      try {
        _selectedDob = DateFormat('dd MMM yyyy').parse(user.dob);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _aadhaarNoController.dispose();
    _aadhaarNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _pickDob() {
    HapticFeedback.lightImpact();
    final initial = _selectedDob ?? DateTime(2000, 1, 1);
    setState(() => _selectedDob ??= initial);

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
                    'Date of Birth',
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
                initialDateTime: initial,
                minimumDate: DateTime(1945, 1, 1),
                maximumDate: DateTime.now().subtract(const Duration(days: 365 * 14)),
                onDateTimeChanged: (date) {
                  setState(() => _selectedDob = date);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAddressFromMap() async {
    HapticFeedback.lightImpact();
    final picked = await Navigator.push<PickedLocation>(
      context,
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => LocationPickerScreen(
          initialAddress: _addressController.text.trim(),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _addressController.text = picked.address;
        _addressLat = picked.latitude;
        _addressLng = picked.longitude;
      });
    }
  }

  void _showAadhaarUploadSheet() {
    HapticFeedback.lightImpact();
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Upload Aadhaar Card'),
        message: const Text(
          'Upload a clear photo of your Aadhaar card. Admin will verify this from the Admin Panel.',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickAadhaarImage(ImageSource.gallery);
            },
            child: const Text('Choose from Photo Library'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickAadhaarImage(ImageSource.camera);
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

  Future<void> _pickAadhaarImage(ImageSource source) async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          setState(() {
            _aadhaarImagePath = file.path;
            _aadhaarImageBytes = bytes;
          });
        }
      }
    } catch (e) {
      debugPrint('Aadhaar image pick error: $e');
    }
  }

  void _showValidationError(String msg) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Required Details'),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(msg),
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

  Future<void> _submitProfile() async {
    final first = _firstNameController.text.trim();
    final middle = _middleNameController.text.trim();
    final last = _lastNameController.text.trim();
    final mobile = _mobileController.text.trim();
    final address = _addressController.text.trim();
    final aadhaarDigits = _aadhaarNoController.text.replaceAll(RegExp(r'\D'), '');
    final aadhaarName = _aadhaarNameController.text.trim();

    if (first.isEmpty || last.isEmpty) {
      _showValidationError('Please enter your First Name and Last Name.');
      return;
    }
    if (mobile.length < 10) {
      _showValidationError('Please enter a valid Mobile Number.');
      return;
    }
    if (address.isEmpty) {
      _showValidationError('Please enter your Present Address.');
      return;
    }
    if (_selectedDob == null) {
      _showValidationError('Please select your Date of Birth (DOB).');
      return;
    }
    if (aadhaarName.isEmpty) {
      _showValidationError('Please enter your Name as per Aadhaar.');
      return;
    }
    if (aadhaarDigits.length != 12) {
      _showValidationError('Please enter a valid 12-digit Aadhaar Card Number.');
      return;
    }
    if (_aadhaarImagePath.isEmpty) {
      _showValidationError('Please upload your Aadhaar Card photo for Admin verification.');
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() => _isSaving = true);

    final dobString = DateFormat('dd MMM yyyy').format(_selectedDob!);
    final provider = Provider.of<JobProvider>(context, listen: false);
    final saved = await provider.saveProfileAndKyc(
      firstName: first,
      middleName: middle,
      lastName: last,
      mobileNumber: mobile,
      presentAddress: address,
      latitude: _addressLat,
      longitude: _addressLng,
      aadhaarNumber: aadhaarDigits,
      nameAsPerAadhaar: aadhaarName,
      dob: dobString,
      aadhaarImagePath: _aadhaarImagePath,
      aadhaarImageBytes: _aadhaarImageBytes,
      bio: _bioController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!saved) {
      _showValidationError(
        provider.lastErrorMessage ??
            'Could not save profile to Firebase. Please check your internet connection or Firebase Storage permissions and try again.',
      );
      return;
    }

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(CupertinoIcons.checkmark_seal_fill, color: DohiveTheme.primaryTeal, size: 24),
            SizedBox(width: 8),
            Text('Profile Saved!'),
          ],
        ),
        content: const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Your profile is complete and your Aadhaar has been submitted for Admin verification. You can now open cards, apply, and post work!',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<JobProvider>(context).currentUser;
    final hasVerifiedMobile = user.mobileNumber.isNotEmpty;

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        middle: const Text(
          'Create Profile & KYC',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Admin Verification Info Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: const [
                    Icon(CupertinoIcons.shield_lefthalf_fill,
                        color: Color(0xFFB45309), size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Admin verifies your Aadhaar details from the Admin Panel to keep Dohive safe and trusted.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF92400E),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text('Personal Details', style: DohiveTheme.headingMedium),
              const SizedBox(height: 12),

              _buildFieldLabel('First Name *'),
              _buildAppleInput(
                controller: _firstNameController,
                placeholder: 'Enter first name',
                capitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Middle Name'),
                        _buildAppleInput(
                          controller: _middleNameController,
                          placeholder: 'Optional',
                          capitalization: TextCapitalization.words,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Last Name *'),
                        _buildAppleInput(
                          controller: _lastNameController,
                          placeholder: 'Last name',
                          capitalization: TextCapitalization.words,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              _buildFieldLabel('Mobile No. *'),
              CupertinoTextField(
                controller: _mobileController,
                readOnly: hasVerifiedMobile,
                placeholder: '+91 9876543210',
                keyboardType: TextInputType.phone,
                padding: const EdgeInsets.all(14),
                suffix: hasVerifiedMobile
                    ? Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(CupertinoIcons.checkmark_seal_fill,
                                color: DohiveTheme.successGreen, size: 17),
                            SizedBox(width: 4),
                            Text(
                              'Verified',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: DohiveTheme.successGreen,
                              ),
                            ),
                          ],
                        ),
                      )
                    : null,
                style: TextStyle(
                  fontSize: 14,
                  color: hasVerifiedMobile
                      ? DohiveTheme.textSecondary
                      : DohiveTheme.textPrimary,
                ),
                decoration: BoxDecoration(
                  color: hasVerifiedMobile ? const Color(0xFFF1F5F9) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
              ),

              const SizedBox(height: 14),

              _buildFieldLabel('Date of Birth (DOB) *'),
              GestureDetector(
                onTap: _pickDob,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedDob != null
                            ? DateFormat('dd MMM yyyy').format(_selectedDob!)
                            : 'Select Date of Birth',
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedDob != null
                              ? DohiveTheme.textPrimary
                              : DohiveTheme.textMuted,
                          fontWeight: _selectedDob != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      Icon(CupertinoIcons.calendar,
                          size: 19, color: DohiveTheme.primaryTeal),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFieldLabel('Present Address *'),
                  GestureDetector(
                    onTap: _pickAddressFromMap,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Icon(CupertinoIcons.map_pin_ellipse,
                              size: 14, color: DohiveTheme.primaryTeal),
                          const SizedBox(width: 4),
                          Text(
                            'Pick on Map',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: DohiveTheme.primaryTeal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              _buildAppleInput(
                controller: _addressController,
                placeholder: 'House/Flat no., Street, Area, City, Pincode',
                maxLines: 2,
              ),

              const SizedBox(height: 24),

              Text('Aadhaar Verification (KYC)', style: DohiveTheme.headingMedium),
              const SizedBox(height: 12),

              _buildFieldLabel('Name as per Aadhaar *'),
              _buildAppleInput(
                controller: _aadhaarNameController,
                placeholder: 'Exact full name printed on Aadhaar card',
                capitalization: TextCapitalization.words,
              ),

              const SizedBox(height: 14),

              _buildFieldLabel('Aadhaar Card No. (12 Digits) *'),
              CupertinoTextField(
                controller: _aadhaarNoController,
                placeholder: 'XXXX XXXX XXXX',
                keyboardType: TextInputType.number,
                maxLength: 12,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                padding: const EdgeInsets.all(14),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: Color(0xFF0F172A),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
              ),

              const SizedBox(height: 14),

              _buildFieldLabel('Aadhaar Card Upload *'),
              GestureDetector(
                onTap: _showAadhaarUploadSheet,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _aadhaarImagePath.isNotEmpty
                        ? DohiveTheme.mintSoft
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _aadhaarImagePath.isNotEmpty
                          ? DohiveTheme.primaryTeal
                          : const Color(0xFFE2E8F0),
                      width: 1.2,
                    ),
                  ),
                  child: _aadhaarImagePath.isEmpty
                      ? Column(
                          children: [
                            Icon(
                              CupertinoIcons.doc_text_viewfinder,
                              size: 38,
                              color: DohiveTheme.primaryTeal,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to Upload Aadhaar Card Photo',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DohiveTheme.primaryTeal,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Front photo • Clear & readable for Admin review',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DohiveTheme.textSecondary,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 72,
                                height: 52,
                                child: _aadhaarImageBytes != null
                                    ? Image.memory(
                                        _aadhaarImageBytes!,
                                        fit: BoxFit.cover,
                                      )
                                    : (kIsWeb || _aadhaarImagePath.startsWith('http')
                                        ? Image.network(
                                            _aadhaarImagePath,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => const Icon(
                                              CupertinoIcons.photo,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          )
                                        : Image.file(
                                            File(_aadhaarImagePath),
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => const Icon(
                                              CupertinoIcons.photo,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          )),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aadhaar Card Attached',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: DohiveTheme.primaryTealDark,
                                    ),
                                  ),
                                  const Text(
                                    'Tap to replace image',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              color: DohiveTheme.primaryTeal,
                              size: 22,
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 16),

              _buildFieldLabel('Short Bio (Optional)'),
              _buildAppleInput(
                controller: _bioController,
                placeholder: 'Tell employers/clients about your skills & experience...',
                maxLines: 2,
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: CupertinoButton(
                  color: DohiveTheme.coral,
                  borderRadius: BorderRadius.circular(16),
                  padding: EdgeInsets.zero,
                  onPressed: _isSaving ? null : _submitProfile,
                  child: _isSaving
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Text(
                          'Save Profile & Submit for Verification',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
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
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      maxLines: maxLines,
      textCapitalization: capitalization,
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
