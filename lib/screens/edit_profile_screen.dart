import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import 'update_email_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _isLoading = false;
  bool _showChangePassword = false;
  late final TextEditingController _otpController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;
  String _changePasswordStep = 'send'; // 'send' or 'verify'
  bool _cpLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: Session.name);
    _phoneController = TextEditingController(text: Session.phone);
    _otpController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    // 1. Update locally
    await Session.updateProfile(
      name: name,
      phone: phone,
      college: '',
    );

    // 2. Sync to Google Sheet Backend (Users sheet)
    final res = await ApiService.updateProfile(
      email: Session.email,
      name: name,
      phone: phone,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated and saved to server!')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(res.message.isNotEmpty
                ? res.message
                : 'Saved locally, server sync failed')),
      );
      Navigator.pop(context, true);
    }
  }

  // ---- Change Password with OTP ----

  Future<void> _sendPasswordOtp() async {
    if (Session.email.isEmpty) {
      _toast('No email on account.');
      return;
    }
    setState(() => _cpLoading = true);
    final res = await ApiService.requestPasswordOtp(Session.email);
    if (mounted) setState(() => _cpLoading = false);
    if (res.ok) {
      setState(() => _changePasswordStep = 'verify');
      _toast('Verification code sent to ${Session.email}');
    } else {
      _toast(res.message.isEmpty ? 'Could not send code.' : res.message);
    }
  }

  Future<void> _submitChangePassword() async {
    final code = _otpController.text.trim();
    final npw = _newPasswordController.text.trim();
    final cpw = _confirmPasswordController.text.trim();
    if (code.isEmpty || npw.isEmpty || cpw.isEmpty) {
      _toast('Fill all fields.');
      return;
    }
    if (npw.length < 6) {
      _toast('Password must be at least 6 characters.');
      return;
    }
    if (npw != cpw) {
      _toast('Passwords do not match.');
      return;
    }
    setState(() => _cpLoading = true);
    final res = await ApiService.changePassword(
      email: Session.email,
      code: code,
      newPassword: npw,
    );
    if (mounted) setState(() => _cpLoading = false);
    if (res.ok) {
      setState(() => _showChangePassword = false);
      _otpController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _changePasswordStep = 'send';
      _toast('Password changed successfully.');
    } else {
      _toast(res.message.isEmpty ? 'Password change failed.' : res.message);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: AppColors.textDark,
        title: const Text('Edit Profile',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          Session.initial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                      const Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          backgroundColor: Colors.white,
                          radius: 15,
                          child: CircleAvatar(
                            backgroundColor: AppColors.primary,
                            radius: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Email Address',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted)),
                    TextButton(
                      style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero),
                      onPressed: () async {
                        final updated = await Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const UpdateEmailScreen()),
                        );
                        if (updated == true && mounted) setState(() {});
                      },
                      child: const Text('Update Email',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined,
                          color: AppColors.textMuted, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(Session.email,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13.5)),
                      ),
                      const Icon(Icons.verified_rounded,
                          color: Color(0xFF2FAE60), size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'Your name',
                  icon: Icons.person_outline_rounded,
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Enter your full name'
                      : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: 'Mobile number for delivery updates',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                Row(
                  children: [
                    const Text('Change Password',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted)),
                    const Spacer(),
                    TextButton(
                      onPressed: _cpLoading
                          ? null
                          : () => setState(
                              () => _showChangePassword = !_showChangePassword),
                      child: Text(
                        _showChangePassword ? 'Hide' : 'Change',
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                if (_showChangePassword) ...[
                  const SizedBox(height: 12),
                  if (_changePasswordStep == 'send') ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.email_outlined,
                              color: AppColors.textMuted, size: 18),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(Session.email,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      text:
                          _cpLoading ? 'Sending...' : 'Send Verification Code',
                      isLoading: _cpLoading,
                      onPressed: _sendPasswordOtp,
                    ),
                  ] else ...[
                    CustomTextField(
                      controller: _otpController,
                      label: 'Verification Code',
                      hint: '6-digit code sent to email',
                      icon: Icons.vpn_key_rounded,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _newPasswordController,
                      label: 'New Password',
                      hint: 'At least 6 characters',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirm New Password',
                      hint: 'Re-enter new password',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      text: _cpLoading ? 'Changing...' : 'Change Password',
                      isLoading: _cpLoading,
                      onPressed: _submitChangePassword,
                    ),
                  ],
                ],
                const SizedBox(height: 32),
                PrimaryButton(
                  text: 'Save Changes',
                  isLoading: _isLoading,
                  onPressed: _saveProfile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
