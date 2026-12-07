import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/auth/controllers/auth_controller.dart';
import 'package:peace_channel/shared/widgets/image_source_sheet.dart';

/// Registration screen matching `register.jpeg` and `register1.jpeg`.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.controller,
    required this.onBackToLogin,
  });

  final AuthController controller;
  final VoidCallback onBackToLogin;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _imagePicker = ImagePicker();

  String _gender = 'Male';
  String? _avatarPath;
  bool _obscurePassword = true;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final ok = await widget.controller.register(
      fullName: _fullNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      phone: _phoneController.text,
      gender: _gender,
      avatarPath: _avatarPath,
    );
    if (!mounted || ok) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ??
                'Registration failed. Please try again.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
  }

  Future<void> _handleAvatarTap() async {
    FocusScope.of(context).unfocus();
    final source = await showImageSourceSheet(context);

    if (source == null || !mounted) return;
    await _pickAvatar(source);
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      final pickedPath = file?.path;

      if (!mounted || pickedPath == null || pickedPath.isEmpty) return;
      setState(() => _avatarPath = pickedPath);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final isDenied = error.code.toLowerCase().contains('denied');
      _showAvatarError(
        isDenied
            ? 'Permission denied. Please allow camera/photo access in settings.'
            : 'Unable to access camera or gallery. Please try again.',
      );
    } catch (_) {
      if (!mounted) return;
      _showAvatarError(
        'Could not load the selected image. Please try another.',
      );
    }
  }

  void _showAvatarError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.primaryBlue,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: widget.onBackToLogin,
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                        ),
                        tooltip: 'Back to Login',
                      ),
                    ),
                    Image.asset(
                      AppAssets.banner,
                      height: 70,
                      fit: BoxFit.contain,
                      semanticLabel: 'PEACE CHANNEL',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(26, 26, 26, 28),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _autovalidateMode,
                      child: ListenableBuilder(
                        listenable: widget.controller,
                        builder: (context, _) {
                          final busy = widget.controller.isBusy;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Create Account',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 27,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Make sure you have access to the entered Email ID /\nPhone Number.',
                                style: TextStyle(
                                  fontFamily: 'Lato',
                                  fontSize: 13.5,
                                  height: 1.35,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Center(
                                child: InkWell(
                                  onTap: busy ? null : _handleAvatarTap,
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 118,
                                    height: 118,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.border,
                                        width: 1.4,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: _avatarPath != null
                                        ? ClipOval(
                                            child: Image.file(
                                              File(_avatarPath!),
                                              width: 118,
                                              height: 118,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                        : Image.asset(
                                            AppAssets.categoryImg,
                                            width: 58,
                                            height: 58,
                                            fit: BoxFit.contain,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  Expanded(
                                    child: _GenderButton(
                                      label: 'Male',
                                      icon: Icons.male,
                                      selected: _gender == 'Male',
                                      onTap: busy
                                          ? null
                                          : () =>
                                              setState(() => _gender = 'Male'),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _GenderButton(
                                      label: 'Female',
                                      icon: Icons.female,
                                      selected: _gender == 'Female',
                                      onTap: busy
                                          ? null
                                          : () => setState(
                                              () => _gender = 'Female',
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _fullNameController,
                                enabled: !busy,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _underlineDecoration('Full Name'),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Full Name is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _emailController,
                                enabled: !busy,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: _underlineDecoration('Email ID'),
                                validator: (value) {
                                  final trimmed = value?.trim() ?? '';
                                  if (trimmed.isEmpty) {
                                    return 'Email ID is required';
                                  }
                                  if (!_emailRegex.hasMatch(trimmed)) {
                                    return 'Enter a valid email address';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                enabled: !busy,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.next,
                                decoration: _underlineDecoration(
                                  'Password',
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Password is required';
                                  }
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _phoneController,
                                enabled: !busy,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.done,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                decoration: _underlineDecoration(
                                  'Phone Number',
                                  prefixText: '+91  |  ',
                                ),
                                onFieldSubmitted: (_) => _handleRegister(),
                                validator: (value) {
                                  final digits = (value ?? '').trim();
                                  if (digits.length != 10) {
                                    return 'Enter a valid 10-digit phone number';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 22),
                              RichText(
                                textAlign: TextAlign.center,
                                text: const TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'Lato',
                                    fontSize: 13,
                                    height: 1.4,
                                    color: AppColors.textMuted,
                                  ),
                                  children: [
                                    TextSpan(
                                      text:
                                          'By registering, you agree to the ',
                                    ),
                                    TextSpan(
                                      text: 'Terms & Privacy Policy',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          ' of Peace Channel Movement, Nagaland',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: busy ? null : _handleRegister,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryBlue,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: busy
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.3,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Register',
                                          style: TextStyle(
                                            fontFamily: 'Lato',
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _underlineDecoration(
    String hint, {
    String? prefixText,
    Widget? suffixIcon,
  }) {
    const underline = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.border, width: 1.2),
    );
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        fontFamily: 'Lato',
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textMuted,
      ),
      hintStyle: const TextStyle(
        fontFamily: 'Lato',
        fontSize: 16,
        color: AppColors.textMuted,
      ),
      filled: false,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: underline,
      enabledBorder: underline,
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.primaryBlue, width: 1.6),
      ),
    );
  }
}

class _GenderButton extends StatelessWidget {
  const _GenderButton({
    required this.label,
    required this.icon,
    required this.selected,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: selected ? AppColors.primaryBlue : const Color(0xFFF1F3F5),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
