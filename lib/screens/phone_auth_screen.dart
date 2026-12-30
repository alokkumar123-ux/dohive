import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../services/firebase_service.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _otpSent = false;
  bool _isLoading = false;
  String? _verificationId;
  ConfirmationResult? _webConfirmation;
  int? _resendToken;
  String? _errorMessage;

  int _resendSeconds = 30;
  Timer? _resendTimer;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String get _fullPhoneNumber {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length == 12) {
      return '+$digits';
    }
    return '+91$digits';
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      setState(() => _errorMessage = 'Please enter a valid 10-digit mobile number.');
      return;
    }

    HapticFeedback.mediumImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (kIsWeb) {
        final confirmation = await FirebaseService().sendWebOtp(_fullPhoneNumber);
        if (!mounted) return;
        setState(() {
          _webConfirmation = confirmation;
          _isLoading = false;
          _otpSent = true;
        });
        _startResendCountdown();
        return;
      }
      await FirebaseService().verifyPhoneNumber(
        phoneNumber: _fullPhoneNumber,
        forceResendingToken: isResend ? _resendToken : null,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final result = await FirebaseService().signInWithCredential(credential);
            if (!mounted) return;
            if (result?.user != null) {
              await Provider.of<JobProvider>(context, listen: false).onAuthSuccess(
                uid: result!.user!.uid,
                phoneNumber: result.user!.phoneNumber ?? _fullPhoneNumber,
              );
            }
          } catch (_) {}
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = e.message ?? 'Phone verification failed. Please check your number or Firebase Phone Auth settings.';
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _otpSent = true;
            _verificationId = verificationId;
            _resendToken = resendToken;
            _errorMessage = null;
          });
          _startResendCountdown();
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message ?? 'Failed to send OTP.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to reach Firebase Phone Auth. Please try again.';
      });
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() => _errorMessage = 'Please enter the 6-digit OTP code.');
      return;
    }
    if (_verificationId == null && _webConfirmation == null) {
      setState(() => _errorMessage = 'Verification session expired. Please resend OTP.');
      return;
    }

    HapticFeedback.heavyImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final confirmation = _webConfirmation;
      final result = confirmation != null
          ? await confirmation.confirm(code)
          : await FirebaseService().signInWithOtp(
              verificationId: _verificationId!,
              smsCode: code,
            );
      if (!mounted) return;
      if (result?.user != null) {
        await Provider.of<JobProvider>(context, listen: false).onAuthSuccess(
          uid: result!.user!.uid,
          phoneNumber: result.user!.phoneNumber ?? _fullPhoneNumber,
        );
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not verify OTP. Please try again.';
        });
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.code == 'invalid-verification-code'
            ? 'Incorrect OTP code. Please check and try again.'
            : (e.message ?? 'Verification failed.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'OTP verification failed. Please retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DohiveTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Brand Header
              Row(
                children: [
                  Text('Dohive', style: DohiveTheme.logoStyle.copyWith(fontSize: 32)),
                  Container(
                    margin: const EdgeInsets.only(left: 4, top: 6),
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: DohiveTheme.primaryTealLight,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Jobs. Gigs. A Brighter You.',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: DohiveTheme.textSecondary,
                ),
              ),

              const SizedBox(height: 36),

              // Card Container
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: DohiveTheme.borderSubtle),
                  boxShadow: DohiveTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: DohiveTheme.mintSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _otpSent
                            ? CupertinoIcons.lock_shield_fill
                            : CupertinoIcons.device_phone_portrait,
                        color: DohiveTheme.primaryTeal,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _otpSent ? 'Verify Mobile Number' : 'Login with Mobile',
                      style: DohiveTheme.headingLarge.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _otpSent
                          ? 'Enter the 6-digit OTP sent to $_fullPhoneNumber'
                          : 'Enter your mobile number to browse jobs, gigs, and freelance work.',
                      style: DohiveTheme.bodyRegular.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 22),

                    if (!_otpSent) ...[
                      const Text(
                        'Mobile Number',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: DohiveTheme.borderSubtle),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🇮🇳 +91',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CupertinoTextField(
                              controller: _phoneController,
                              placeholder: '98765 43210',
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.1,
                                color: Color(0xFF0F172A),
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: DohiveTheme.borderSubtle),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '6-Digit OTP',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          GestureDetector(
                            onTap: _isLoading
                                ? null
                                : () => setState(() {
                                      _otpSent = false;
                                      _verificationId = null;
                                      _webConfirmation = null;
                                      _otpController.clear();
                                      _errorMessage = null;
                                    }),
                            child: Text(
                              'Change number',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: DohiveTheme.primaryTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      CupertinoTextField(
                        controller: _otpController,
                        placeholder: '• • • • • •',
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: DohiveTheme.borderSubtle),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _resendSeconds > 0
                            ? Text(
                                'Resend OTP in ${_resendSeconds}s',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: DohiveTheme.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            : GestureDetector(
                                onTap: _isLoading ? null : () => _sendOtp(isResend: true),
                                child: Text(
                                  'Resend OTP',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: DohiveTheme.primaryTeal,
                                  ),
                                ),
                              ),
                      ),
                    ],

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DohiveTheme.coralSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.exclamationmark_circle_fill,
                                color: DohiveTheme.coral, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: DohiveTheme.coral,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CupertinoButton(
                        color: DohiveTheme.coral,
                        borderRadius: BorderRadius.circular(16),
                        padding: EdgeInsets.zero,
                        onPressed: _isLoading
                            ? null
                            : (_otpSent ? _verifyOtp : () => _sendOtp()),
                        child: _isLoading
                            ? const CupertinoActivityIndicator(color: Colors.white)
                            : Text(
                                _otpSent ? 'Verify & Continue' : 'Send OTP',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Center(
                child: Text(
                  'Secured by Firebase Phone Verification',
                  style: TextStyle(
                    fontSize: 12,
                    color: DohiveTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
