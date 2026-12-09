import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class UpdateEmailScreen extends StatefulWidget {
  const UpdateEmailScreen({super.key});

  @override
  State<UpdateEmailScreen> createState() => _UpdateEmailScreenState();
}

class _UpdateEmailScreenState extends State<UpdateEmailScreen> {
  final _newEmailController = TextEditingController();
  final _codeController = TextEditingController();

  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _newEmailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendCode() async {
    final newEmail = _newEmailController.text.trim().toLowerCase();
    if (newEmail.isEmpty || !newEmail.contains('@')) {
      _toast('Enter a valid new email address');
      return;
    }
    if (newEmail == Session.email.toLowerCase()) {
      _toast('New email must be different from current email');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ApiService.sendEmailUpdateOtp(
      oldEmail: Session.email,
      newEmail: newEmail,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    _toast(res.message);
    if (res.ok) {
      setState(() => _codeSent = true);
    }
  }

  Future<void> _verifyAndUpdate() async {
    final newEmail = _newEmailController.text.trim().toLowerCase();
    final code = _codeController.text.trim();

    if (code.length != 6) {
      _toast('Enter the 6-digit code');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ApiService.updateEmail(
      oldEmail: Session.email,
      newEmail: newEmail,
      code: code,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    _toast(res.message);
    if (res.ok) {
      await Session.set(name: Session.name, email: newEmail, phone: Session.phone);
      if (!mounted) return;
      Navigator.pop(context, true);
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
        title: const Text('Update Email', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Current Email', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined, color: AppColors.textMuted, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(Session.email, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (!_codeSent) ...[
                CustomTextField(
                  controller: _newEmailController,
                  label: 'New Email Address',
                  hint: 'Enter your new email',
                  icon: Icons.mark_email_read_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: 'Send Verification Code',
                  isLoading: _isLoading,
                  onPressed: _sendCode,
                ),
              ] else ...[
                Text(
                  'We sent a 6-digit verification code to ${_newEmailController.text.trim()}.',
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  controller: _codeController,
                  label: '6-Digit Verification Code',
                  hint: 'e.g. 123456',
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: 'Verify & Update Email',
                  isLoading: _isLoading,
                  onPressed: _verifyAndUpdate,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

