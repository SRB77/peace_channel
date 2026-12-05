import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/events/controllers/research_controller.dart';
import 'package:peace_channel/features/events/models/research_submission.dart';
import 'package:peace_channel/features/events/services/research_repository.dart';

/// Form screen for submitting a Research & Publications entry to Firestore
/// `researches`, matching the Research & Publications reference UI.
class ResearchPublicationFormPage extends StatefulWidget {
  const ResearchPublicationFormPage({
    super.key,
    this.repository,
    this.controller,
    this.onSubmitted,
  });

  final ResearchRepository? repository;
  final ResearchController? controller;
  final VoidCallback? onSubmitted;

  @override
  State<ResearchPublicationFormPage> createState() =>
      _ResearchPublicationFormPageState();
}

class _ResearchPublicationFormPageState
    extends State<ResearchPublicationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _serialNumberController = TextEditingController();
  final _researchTitleController = TextEditingController();
  final _bookNameController = TextEditingController();
  final _authorNameController = TextEditingController();
  final _publishedByController = TextEditingController();
  final _yearController = TextEditingController();

  late final ResearchController _controller;
  late final bool _ownsController;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ?? ResearchController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _serialNumberController.dispose();
    _researchTitleController.dispose();
    _bookNameController.dispose();
    _authorNameController.dispose();
    _publishedByController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleSubmit() async {
    if (_controller.isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final submission = ResearchSubmission(
      serialNumber: _serialNumberController.text,
      researchTitle: _researchTitleController.text,
      bookName: _bookNameController.text,
      authorName: _authorNameController.text,
      publishedBy: _publishedByController.text,
      yearOfPublication: _yearController.text,
    );

    final ok = await _controller.submit(submission);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Research & Publication submitted successfully.'),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      widget.onSubmitted?.call();
      Navigator.of(context).maybePop();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _controller.errorMessage ??
                  'Could not submit research record. Please try again.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  InputDecoration _fieldDecoration({required String hintText}) {
    const baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: Color(0xFFD1D5DB), width: 1.1),
    );
    const focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: AppColors.primaryBlue, width: 1.6),
    );
    const errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: AppColors.error, width: 1.3),
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 15,
        color: AppColors.placeholder,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
      counterText: '',
    );
  }

  String? _requiredValidator(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required';
    }
    return null;
  }

  String? _yearValidator(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Year of Publication is required';
    }
    final year = int.tryParse(trimmed);
    final maxYear = DateTime.now().year + 1;
    if (year == null || trimmed.length != 4 || year < 1900 || year > maxYear) {
      return 'Enter a valid 4-digit year';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = _controller.isSubmitting;

    return Material(
      color: AppColors.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: isSubmitting
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Research & Publications',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Please make sure all the required fields are properly filled.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
              ),
              const SizedBox(height: 20),
              const _ResearchFieldLabel(text: 'Serial Number'),
              TextFormField(
                controller: _serialNumberController,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Serial Number'),
                validator: (value) =>
                    _requiredValidator(value, 'Serial Number'),
              ),
              const SizedBox(height: 16),
              const _ResearchFieldLabel(text: 'Research Title'),
              TextFormField(
                controller: _researchTitleController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Research Title'),
                validator: (value) =>
                    _requiredValidator(value, 'Research Title'),
              ),
              const SizedBox(height: 16),
              const _ResearchFieldLabel(text: 'Book Name'),
              TextFormField(
                controller: _bookNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Book Name'),
                validator: (value) => _requiredValidator(value, 'Book Name'),
              ),
              const SizedBox(height: 16),
              const _ResearchFieldLabel(text: "Author's Name"),
              TextFormField(
                controller: _authorNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration:
                    _fieldDecoration(hintText: "Enter Author's Name"),
                validator: (value) =>
                    _requiredValidator(value, "Author's Name"),
              ),
              const SizedBox(height: 16),
              const _ResearchFieldLabel(text: 'Published By'),
              TextFormField(
                controller: _publishedByController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration:
                    _fieldDecoration(hintText: "Enter Publisher's Name"),
                validator: (value) =>
                    _requiredValidator(value, 'Published By'),
              ),
              const SizedBox(height: 16),
              const _ResearchFieldLabel(text: 'Year of Publication'),
              TextFormField(
                controller: _yearController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.done,
                decoration: _fieldDecoration(hintText: 'Enter Year'),
                validator: _yearValidator,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.primaryBlue.withValues(alpha: 0.65),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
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
}

class _ResearchFieldLabel extends StatelessWidget {
  const _ResearchFieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        '$text *',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
      ),
    );
  }
}
