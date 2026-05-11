import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/theme/app_theme.dart';

/// TOTP MFA enrollment screen.
/// Shows a QR code (or copyable URI) and verifies the first code before
/// finalizing enrollment.
class MfaEnrollmentPage extends StatefulWidget {
  const MfaEnrollmentPage({super.key});

  @override
  State<MfaEnrollmentPage> createState() => _MfaEnrollmentPageState();
}

class _MfaEnrollmentPageState extends State<MfaEnrollmentPage> {
  final _authService = Get.find<FirebaseAuthService>();
  final _otpController = TextEditingController();

  TotpSecret? _secret;
  String? _totpUri;
  bool _loading = true;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startEnrollment();
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _startEnrollment() async {
    setState(() { _loading = true; _error = null; });
    final secret = await _authService.startTotpEnrollment();
    if (secret == null) {
      setState(() { _loading = false; _error = 'Could not start MFA setup. Please try again.'; });
      return;
    }
    final user = _authService.currentUser;
    final uri = await secret.generateQrCodeUrl(
      accountName: user?.email ?? 'SoberSynq',
      issuer: 'SoberSynq',
    );
    setState(() { _secret = secret; _totpUri = uri; _loading = false; });
  }

  Future<void> _verify() async {
    final code = _otpController.text.trim();
    if (code.length != 6) {
      setState(() { _error = 'Enter the 6-digit code from your authenticator app.'; });
      return;
    }
    setState(() { _verifying = true; _error = null; });
    final ok = await _authService.finalizeTotpEnrollment(_secret!, code);
    setState(() { _verifying = false; });
    if (ok) {
      Get.back(result: true);
      Get.snackbar(
        'MFA Enabled',
        'Two-factor authentication is now active on your account.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    } else {
      setState(() { _error = 'Invalid code. Please try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppTheme.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Two-Factor Authentication',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Scan with your authenticator app',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Use Google Authenticator, Authy, or any TOTP app to scan the QR code below.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
                    ),
                    const SizedBox(height: 28),
                    if (_totpUri != null)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: QrImageView(
                            data: _totpUri!,
                            version: QrVersions.auto,
                            size: 200,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    if (_secret != null) ...[
                      const Text(
                        'Or enter the key manually:',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: _secret!.secretKey));
                          Get.snackbar('Copied', 'Secret key copied to clipboard',
                              snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 2));
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.divider),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _secret!.secretKey,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 13,
                                    letterSpacing: 1.5,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              const Icon(Icons.copy, color: AppTheme.textSecondary, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    const Text(
                      'Enter the 6-digit code shown in your app to confirm setup:',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        letterSpacing: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '000000',
                        hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.4), fontSize: 24, letterSpacing: 8),
                        filled: true,
                        fillColor: AppTheme.surfaceColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.divider),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.divider),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.accentPurple),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: AppTheme.crisis, fontSize: 13)),
                    ],
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _verifying ? null : _verify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.buttonColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _verifying
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Activate 2FA', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
