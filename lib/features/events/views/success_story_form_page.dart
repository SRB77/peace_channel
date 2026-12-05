import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/events/controllers/success_story_controller.dart';
import 'package:peace_channel/features/events/models/success_story_submission.dart';
import 'package:peace_channel/features/events/services/success_story_repository.dart';

/// Form screen for submitting a Success Story entry to Firestore
/// `success_stories`, matching the Success Story reference screenshots.
class SuccessStoryFormPage extends StatefulWidget {
  const SuccessStoryFormPage({
    super.key,
    this.repository,
    this.controller,
    this.onSubmitted,
  });

  final SuccessStoryRepository? repository;
  final SuccessStoryController? controller;
  final VoidCallback? onSubmitted;

  @override
  State<SuccessStoryFormPage> createState() => _SuccessStoryFormPageState();
}

class _SuccessStoryFormPageState extends State<SuccessStoryFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _introductionController = TextEditingController();
  final _backgroundController = TextEditingController();
  final _interventionController = TextEditingController();
  final _transformationController = TextEditingController();
  final _conclusionController = TextEditingController();

  late final SuccessStoryController _controller;
  late final bool _ownsController;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        SuccessStoryController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _titleController.dispose();
    _introductionController.dispose();
    _backgroundController.dispose();
    _interventionController.dispose();
    _transformationController.dispose();
    _conclusionController.dispose();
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

    final submission = SuccessStorySubmission(
      title: _titleController.text,
      introduction: _introductionController.text,
      background: _backgroundController.text,
      intervention: _interventionController.text,
      transformation: _transformationController.text,
      conclusion: _conclusionController.text,
    );

    final ok = await _controller.submit(submission);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Success Story submitted successfully.'),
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
                  'Could not submit success story. Please try again.',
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
    );
  }

  String? _requiredValidator(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required';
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
                      'Success Story',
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
              const _StoryFieldLabel(text: 'Title'),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Title'),
                validator: (value) => _requiredValidator(value, 'Title'),
              ),
              const SizedBox(height: 16),
              const _StoryFieldLabel(text: 'Introduction'),
              TextFormField(
                controller: _introductionController,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration(hintText: 'Enter Introduction'),
                validator: (value) =>
                    _requiredValidator(value, 'Introduction'),
              ),
              const SizedBox(height: 16),
              const _StoryFieldLabel(text: 'Background'),
              TextFormField(
                controller: _backgroundController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration(hintText: 'Enter Background'),
                validator: (value) => _requiredValidator(value, 'Background'),
              ),
              const SizedBox(height: 16),
              const _StoryFieldLabel(text: 'Intervention'),
              TextFormField(
                controller: _interventionController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration(hintText: 'Enter Intervention'),
                validator: (value) =>
                    _requiredValidator(value, 'Intervention'),
              ),
              const SizedBox(height: 16),
              const _StoryFieldLabel(text: 'Transformation'),
              TextFormField(
                controller: _transformationController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration(hintText: 'Enter Transformation'),
                validator: (value) =>
                    _requiredValidator(value, 'Transformation'),
              ),
              const SizedBox(height: 16),
              const _StoryFieldLabel(text: 'Conclusion'),
              TextFormField(
                controller: _conclusionController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration(hintText: 'Enter Conclusion'),
                validator: (value) => _requiredValidator(value, 'Conclusion'),
              ),
              const SizedBox(height: 22),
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

class _StoryFieldLabel extends StatelessWidget {
  const _StoryFieldLabel({required this.text});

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
