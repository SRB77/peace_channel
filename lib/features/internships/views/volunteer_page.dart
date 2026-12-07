import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/internships/controllers/internship_controller.dart';
import 'package:peace_channel/features/internships/models/internship_application.dart';
import 'package:peace_channel/features/internships/services/internship_repository.dart';

/// Volunteer & Internships application form matching `Volunter1.jpeg` and
/// `Volunter2.jpeg` with full client-side validation and Firestore submission.
class VolunteerPage extends StatefulWidget {
  const VolunteerPage({
    super.key,
    this.repository,
    this.controller,
  });

  final InternshipRepository? repository;
  final InternshipController? controller;

  @override
  State<VolunteerPage> createState() => _VolunteerPageState();
}

class _VolunteerPageState extends State<VolunteerPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _competencyController = TextEditingController();
  final _educationController = TextEditingController();
  final _durationController = TextEditingController();

  late final InternshipController _controller;
  late final bool _ownsController;

  String? _selectedInterestArea;
  String _uid = '';
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        InternshipController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
    _loadUserPrefill();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _competencyController.dispose();
    _educationController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadUserPrefill() async {
    final prefill = await _controller.loadPrefill();
    if (!mounted) return;
    _uid = prefill.uid;
    if (_fullNameController.text.isEmpty && prefill.fullName.isNotEmpty) {
      _fullNameController.text = prefill.fullName;
    }
    if (_emailController.text.isEmpty && prefill.email.isNotEmpty) {
      _emailController.text = prefill.email;
    }
    if (_phoneController.text.isEmpty && prefill.phone.isNotEmpty) {
      _phoneController.text = prefill.phone;
    }
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final application = InternshipApplication(
      interestArea: _selectedInterestArea!,
      fullName: _fullNameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      address: _addressController.text,
      competency: _competencyController.text,
      education: _educationController.text,
      duration: _durationController.text,
      createdBy: _uid,
    );

    final ok = await _controller.submit(application);
    if (!mounted) return;

    if (ok) {
      setState(() {
        _selectedInterestArea = null;
        _autovalidateMode = AutovalidateMode.disabled;
      });
      _addressController.clear();
      _competencyController.clear();
      _educationController.clear();
      _durationController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Internship application submitted successfully!'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.errorMessage ??
                'Unable to submit application. Please try again.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Phone Number is required';
    final normalized =
        digits.length == 12 && digits.startsWith('91') ? digits.substring(2) : digits;
    if (normalized.length != 10) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }

  String? _validateDuration(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Duration is required';
    final days = int.tryParse(trimmed);
    if (days == null || days <= 0) {
      return 'Enter a valid number of days';
    }
    if (days > 3650) {
      return 'Duration cannot exceed 3650 days';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Volunteer & Internships',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Please make sure all the required fields are properly filled.',
                style: TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 14.5,
                  height: 1.35,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              const _FieldLabel('Area of Interest'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedInterestArea,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.textMuted,
                ),
                decoration: _inputDecoration(hintText: 'Select option'),
                items: InternshipController.interestAreas
                    .map(
                      (area) => DropdownMenuItem<String>(
                        value: area,
                        child: Text(
                          area,
                          style: const TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _controller.isSubmitting
                    ? null
                    : (value) => setState(() => _selectedInterestArea = value),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please select an Area of Interest'
                    : null,
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Full Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _fullNameController,
                enabled: !_controller.isSubmitting,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(hintText: 'Enter Full Name'),
                validator: (value) => _validateRequired(value, 'Full Name'),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Email'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                enabled: !_controller.isSubmitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(hintText: 'Enter Email'),
                validator: _validateEmail,
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Phone Number'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                enabled: !_controller.isSubmitting,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                ],
                decoration: _inputDecoration(hintText: 'Enter Phone Number'),
                validator: _validatePhone,
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Address'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _addressController,
                enabled: !_controller.isSubmitting,
                minLines: 4,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                decoration: _inputDecoration(hintText: 'Enter Address'),
                validator: (value) {
                  final base = _validateRequired(value, 'Address');
                  if (base != null) return base;
                  if (value!.trim().length < 5) {
                    return 'Please enter a complete address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Area of Competency'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _competencyController,
                enabled: !_controller.isSubmitting,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration:
                    _inputDecoration(hintText: 'Enter Area of Competency'),
                validator: (value) =>
                    _validateRequired(value, 'Area of Competency'),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Highest Qualification'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _educationController,
                enabled: !_controller.isSubmitting,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration:
                    _inputDecoration(hintText: 'Enter Education Background'),
                validator: (value) =>
                    _validateRequired(value, 'Highest Qualification'),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Duration (in Days)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _durationController,
                enabled: !_controller.isSubmitting,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration(
                  hintText: 'Total Internship / Volunteer Duration',
                ),
                validator: _validateDuration,
                onFieldSubmitted: (_) => _handleSubmit(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _controller.isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    disabledBackgroundColor:
                        AppColors.primaryBlue.withValues(alpha: 0.6),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _controller.isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Apply Internship',
                          style: TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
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

  InputDecoration _inputDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontFamily: 'Lato',
        fontSize: 15,
        color: AppColors.placeholder,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'Lato',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        children: const [
          TextSpan(
            text: ' *',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
