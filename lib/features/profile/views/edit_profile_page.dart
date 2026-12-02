import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Profile editing screen with avatar, gender toggle, underline fields,
/// validation, and async save action.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    this.initialName = 'Chandan',
    this.initialPhone = '9692731485',
    this.initialGender = 'Male',
    this.avatarUrl,
    this.onSave,
    this.showAppBar = true,
  });

  final String initialName;
  final String initialPhone;
  final String initialGender;
  final String? avatarUrl;
  final FutureOr<bool> Function(String name, String phone, String gender)?
      onSave;
  final bool showAppBar;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _selectedGender;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _phoneController = TextEditingController(
      text: _normalizeIndianPhone(widget.initialPhone),
    );
    _selectedGender = widget.initialGender == 'Female' ? 'Female' : 'Male';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _normalizeIndianPhone(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length > 10 && digitsOnly.startsWith('91')) {
      return digitsOnly.substring(digitsOnly.length - 10);
    }
    return digitsOnly;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();
    final trimmedName = _nameController.text.trim();
    final trimmedPhone = _phoneController.text.trim();

    setState(() => _isSaving = true);
    var saved = true;
    try {
      final callback = widget.onSave;
      if (callback != null) {
        saved = await callback(trimmedName, trimmedPhone, _selectedGender);
      }
    } catch (_) {
      saved = false;
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Profile updated successfully'
                : 'Unable to update profile. Please try again.',
          ),
          backgroundColor: saved ? AppColors.primaryBlue : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  InputDecoration _underlineDecoration({
    required String hintText,
    Widget? prefixIcon,
  }) {
    const baseBorder = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.border, width: 1.2),
    );
    const focusedBorder = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.primaryBlue, width: 1.8),
    );
    const errorBorder = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.error, width: 1.4),
    );

    return InputDecoration(
      filled: false,
      hintText: hintText,
      hintStyle: const TextStyle(
        fontFamily: 'Lato',
        fontSize: 16,
        color: AppColors.placeholder,
      ),
      prefixIcon: prefixIcon,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _EditProfileAvatar(avatarUrl: widget.avatarUrl),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: _GenderButton(
                      label: 'Male',
                      icon: Icons.male,
                      selected: _selectedGender == 'Male',
                      onTap: () => setState(() => _selectedGender = 'Male'),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: _GenderButton(
                      label: 'Female',
                      icon: Icons.female,
                      selected: _selectedGender == 'Female',
                      onTap: () => setState(() => _selectedGender = 'Female'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: _underlineDecoration(hintText: 'Full Name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                style: const TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: _underlineDecoration(
                  hintText: '10-digit mobile number',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Text(
                      '+91  |',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ).copyWith(counterText: ''),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (!RegExp(r'^\d{10}$').hasMatch(trimmed)) {
                    return 'Please enter a valid 10-digit phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Lato',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!widget.showAppBar) {
      return ColoredBox(
        color: AppColors.surface,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: content,
    );
  }
}

class _EditProfileAvatar extends StatelessWidget {
  const _EditProfileAvatar({this.avatarUrl});

  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final hasNetworkAvatar = avatarUrl != null && avatarUrl!.trim().isNotEmpty;

    return Container(
      width: 118,
      height: 118,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryBlue,
          width: 2.5,
        ),
      ),
      child: ClipOval(
        child: hasNetworkAvatar
            ? Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackAvatar(),
              )
            : _fallbackAvatar(),
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      color: AppColors.lightTint,
      alignment: Alignment.center,
      child: Image.asset(
        AppAssets.splash,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.person,
          size: 56,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }
}

class _GenderButton extends StatelessWidget {
  const _GenderButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        selected ? AppColors.primaryBlue : const Color(0xFFEFEFEF);
    final foregroundColor = selected ? Colors.white : AppColors.textPrimary;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: foregroundColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
