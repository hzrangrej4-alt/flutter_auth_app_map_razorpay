import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendResetCode() async {
    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      _toast('Enter a valid email address');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ApiService.forgotPassword(email);
    if (!mounted) return;
    setState(() => _isLoading = false);

    _toast(res.message);
    if (res.ok) {
      setState(() => _codeSent = true);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim().toLowerCase();
    final code = _codeController.text.trim();
    final newPass = _passwordController.text;

    if (code.length != 6) {
      _toast('Enter the 6-digit code sent to your email');
      return;
    }
    if (newPass.length < 6) {
      _toast('Password must be at least 6 characters');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ApiService.resetPassword(
      email: email,
      code: code,
      newPassword: newPass,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    _toast(res.message);
    if (res.ok) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: AppColors.textDark,
        title: const Text('Reset Password', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.lock_reset_rounded, size: 32, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(
                _codeSent ? 'Enter Verification Code' : 'Forgot Password?',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textDark),
              ),
              const SizedBox(height: 6),
              Text(
                _codeSent
                    ? 'Enter the 6-digit reset code sent to ${_emailController.text.trim()} and choose a new password.'
                    : 'Enter your registered email address and we will send you a verification code to reset your password.',
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 24),

              if (!_codeSent) ...[
                CustomTextField(
                  controller: _emailController,
                  label: 'Registered Email',
                  hint: 'name@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: 'Send Verification Code',
                  isLoading: _isLoading,
                  onPressed: _sendResetCode,
                ),
              ] else ...[
                CustomTextField(
                  controller: _codeController,
                  label: '6-Digit Reset Code',
                  hint: 'e.g. 123456',
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  label: 'New Password',
                  hint: 'Enter your new password (min 6 chars)',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: 'Reset & Save Password',
                  isLoading: _isLoading,
                  onPressed: _resetPassword,
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _codeSent = false),
                    child: const Text('Change email address', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

