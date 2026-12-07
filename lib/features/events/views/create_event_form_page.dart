import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/events/controllers/create_event_controller.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/models/event_submission.dart';
import 'package:peace_channel/features/events/models/region_options.dart';
import 'package:peace_channel/features/events/services/event_draft_service.dart';
import 'package:peace_channel/features/events/services/event_repository.dart';
import 'package:peace_channel/features/events/views/in_app_camera_page.dart';

/// In-memory image payload picked from camera or gallery.
class PickedEventImage {
  const PickedEventImage({
    required this.bytes,
    required this.extension,
  });

  final Uint8List bytes;
  final String extension;
}

/// Event creation form matching `eventform1.jpeg` and `eventform2.jpeg` for
/// the 8 standard Peace Channel event categories.
class CreateEventFormPage extends StatefulWidget {
  const CreateEventFormPage({
    super.key,
    required this.category,
    this.repository,
    this.controller,
    this.onPickImage,
    this.onSubmitted,
    this.initialDraft,
    this.initialImage,
  });

  final EventCategory category;
  final EventRepository? repository;
  final CreateEventController? controller;

  /// Optional override used in tests to supply an image without platform UI.
  final Future<PickedEventImage?> Function(ImageSource source)? onPickImage;

  /// Optional callback invoked after an event is successfully submitted.
  final VoidCallback? onSubmitted;

  /// Optional prefilled draft restored after Android process death.
  final EventDraft? initialDraft;

  /// Optional prefilled image restored after Android process death.
  final PickedEventImage? initialImage;

  @override
  State<CreateEventFormPage> createState() => _CreateEventFormPageState();
}

class _CreateEventFormPageState extends State<CreateEventFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _eventTypeController = TextEditingController();
  final _eventNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _maleController = TextEditingController(text: '0');
  final _femaleController = TextEditingController(text: '0');

  late final CreateEventController _controller;
  late final bool _ownsController;
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _imageBytes;
  String _imageExtension = 'jpg';
  bool _showPhotoError = false;

  DateTime? _startingDate;
  DateTime? _endingDate;
  String _selectedState = EventRegionOptions.defaultState;
  String? _selectedDistrict;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CreateEventController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);

    final draft = widget.initialDraft;
    if (draft != null) {
      _eventTypeController.text = draft.eventType;
      _eventNameController.text = draft.eventName;
      _descriptionController.text = draft.description;
      _venueController.text = draft.place;
      _maleController.text = draft.male;
      _femaleController.text = draft.female;
      _startingDate = draft.startingDate;
      _endingDate = draft.endingDate;
      if (EventRegionOptions.states.contains(draft.stateName)) {
        _selectedState = draft.stateName;
        final validDistricts = EventRegionOptions.districtsFor(_selectedState);
        if (draft.district != null && validDistricts.contains(draft.district)) {
          _selectedDistrict = draft.district;
        }
      }
    }

    final initialImage = widget.initialImage;
    if (initialImage != null) {
      _imageBytes = initialImage.bytes;
      _imageExtension = initialImage.extension;
    }
  }

  @override
  void dispose() {
    unawaited(EventDraftService.clearDraft());
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _eventTypeController.dispose();
    _eventNameController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _maleController.dispose();
    _femaleController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showImageSourceSheet() async {
    if (_controller.isSubmitting) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primaryBlue,
                ),
                title: const Text('Take Photo'),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primaryBlue,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;
    await _pickImage(source);
  }

  EventDraft _currentDraft() => EventDraft(
        categoryId: widget.category.id,
        eventType: _eventTypeController.text,
        eventName: _eventNameController.text,
        description: _descriptionController.text,
        startingDate: _startingDate,
        endingDate: _endingDate,
        stateName: _selectedState,
        district: _selectedDistrict,
        place: _venueController.text,
        male: _maleController.text,
        female: _femaleController.text,
      );

  Future<void> _pickImage(ImageSource source) async {
    try {
      PickedEventImage? picked;
      final customPicker = widget.onPickImage;
      if (customPicker != null) {
        picked = await customPicker(source);
      } else if (source == ImageSource.camera &&
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final result = await Navigator.of(context).push<InAppCameraResult>(
          MaterialPageRoute<InAppCameraResult>(
            builder: (_) => const InAppCameraPage(),
          ),
        );
        if (result != null) {
          picked = PickedEventImage(
            bytes: result.bytes,
            extension: result.extension,
          );
        }
      } else {
        await EventDraftService.saveDraft(_currentDraft());
        final file = await _imagePicker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 1600,
        );
        if (file != null) {
          final bytes = await file.readAsBytes();
          final dotIndex = file.name.lastIndexOf('.');
          final ext = dotIndex >= 0 ? file.name.substring(dotIndex + 1) : 'jpg';
          picked = PickedEventImage(bytes: bytes, extension: ext);
        }
      }

      if (!mounted || picked == null) return;
      setState(() {
        _imageBytes = picked!.bytes;
        _imageExtension = picked.extension;
        _showPhotoError = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      final isDenied = (error.code).toLowerCase().contains('denied');
      _showSnackBar(
        isDenied
            ? 'Permission denied. Please allow camera/photo access in settings.'
            : 'Unable to access camera or gallery. Please try again.',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(
        'Could not load the selected image. Please try another.',
        isError: true,
      );
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_startingDate ?? now)
        : (_endingDate ?? _startingDate ?? now);
    final firstDate = isStart ? DateTime(2020) : (_startingDate ?? DateTime(2020));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primaryBlue,
              ),
        ),
        child: child!,
      ),
    );

    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startingDate = picked;
        if (_endingDate != null && _endingDate!.isBefore(picked)) {
          _endingDate = picked;
        }
      } else {
        _endingDate = picked;
      }
    });
  }

  Future<void> _handleSubmit() async {
    if (_controller.isSubmitting) return;
    FocusScope.of(context).unfocus();

    final hasPhoto = _imageBytes != null && _imageBytes!.isNotEmpty;
    final formValid = _formKey.currentState?.validate() ?? false;

    if (!hasPhoto || !formValid) {
      setState(() {
        _showPhotoError = !hasPhoto;
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      if (!hasPhoto) {
        _showSnackBar('Please attach an event photo before submitting.', isError: true);
      }
      return;
    }

    final submission = EventSubmission(
      eventType: _eventTypeController.text,
      type: widget.category.title,
      eventName: _eventNameController.text,
      description: _descriptionController.text,
      startingDate: _startingDate!,
      endingDate: _endingDate!,
      stateName: _selectedState,
      district: _selectedDistrict!,
      place: _venueController.text,
      male: int.tryParse(_maleController.text.trim()) ?? 0,
      female: int.tryParse(_femaleController.text.trim()) ?? 0,
    );

    final ok = await _controller.submit(
      submission,
      imageBytes: _imageBytes,
      imageExtension: _imageExtension,
    );
    if (!mounted) return;

    if (ok) {
      unawaited(EventDraftService.clearDraft());
      _showSnackBar('${widget.category.title} event submitted successfully.');
      widget.onSubmitted?.call();
      Navigator.of(context).maybePop();
    } else {
      _showSnackBar(
        _controller.errorMessage ?? 'Could not submit event. Please try again.',
        isError: true,
      );
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
    );
  }

  static String _formatDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final districts = EventRegionOptions.districtsFor(_selectedState);
    final isSubmitting = _controller.isSubmitting;

    return ColoredBox(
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
                        : () {
                            unawaited(EventDraftService.clearDraft());
                            Navigator.of(context).maybePop();
                          },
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
                      widget.category.title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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
              const SizedBox(height: 18),
              _ImagePickerCard(
                imageBytes: _imageBytes,
                hasError: _showPhotoError,
                onTap: _showImageSourceSheet,
                onClear: isSubmitting
                    ? null
                    : () => setState(() => _imageBytes = null),
              ),
              if (_showPhotoError) ...[
                const SizedBox(height: 6),
                const Text(
                  'Event photo is required.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.error),
                ),
              ],
              const SizedBox(height: 18),
              const _FieldLabel(text: 'Event Type', required: true),
              TextFormField(
                controller: _eventTypeController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Event Type'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Event Type is required'
                    : null,
              ),
              const SizedBox(height: 16),
              const _FieldLabel(text: 'Event Name', required: true),
              TextFormField(
                controller: _eventNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Event Name'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Event Name is required'
                    : null,
              ),
              const SizedBox(height: 16),
              const _FieldLabel(text: 'Description', required: true),
              TextFormField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration:
                    _fieldDecoration(hintText: 'Enter Event Description'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Description is required'
                    : null,
              ),
              const SizedBox(height: 16),
              const _FieldLabel(
                text: 'Starting Date of Program',
                required: true,
              ),
              _DatePickerField(
                value: _startingDate,
                formattedText: _startingDate != null
                    ? _formatDate(_startingDate!)
                    : null,
                onTap: isSubmitting ? null : () => _pickDate(isStart: true),
                validator: (_) =>
                    _startingDate == null ? 'Starting date is required' : null,
              ),
              const SizedBox(height: 16),
              const _FieldLabel(
                text: 'Ending Date of Program',
                required: true,
              ),
              _DatePickerField(
                value: _endingDate,
                formattedText:
                    _endingDate != null ? _formatDate(_endingDate!) : null,
                onTap: isSubmitting ? null : () => _pickDate(isStart: false),
                validator: (_) {
                  if (_endingDate == null) {
                    return 'Ending date is required';
                  }
                  if (_startingDate != null &&
                      _endingDate!.isBefore(_startingDate!)) {
                    return 'Ending date cannot be before start date';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel(text: 'State', required: false),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedState,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          decoration: _fieldDecoration(hintText: 'Select'),
                          items: EventRegionOptions.states
                              .map(
                                (state) => DropdownMenuItem<String>(
                                  value: state,
                                  child: Text(
                                    state,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _selectedState = value;
                                    _selectedDistrict = null;
                                  });
                                },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel(text: 'District', required: true),
                        DropdownButtonFormField<String>(
                          key: ValueKey(_selectedState),
                          initialValue: _selectedDistrict,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          decoration:
                              _fieldDecoration(hintText: 'Select option'),
                          items: districts
                              .map(
                                (district) => DropdownMenuItem<String>(
                                  value: district,
                                  child: Text(
                                    district,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: isSubmitting
                              ? null
                              : (value) =>
                                  setState(() => _selectedDistrict = value),
                          validator: (value) =>
                              (value == null || value.isEmpty)
                                  ? 'Required'
                                  : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _FieldLabel(text: 'Venue', required: true),
              TextFormField(
                controller: _venueController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(hintText: 'Enter Venue'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Venue is required'
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel(
                          text: 'Male Participants',
                          required: true,
                        ),
                        TextFormField(
                          controller: _maleController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _fieldDecoration(hintText: '0'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Required';
                            }
                            return int.tryParse(value.trim()) == null
                                ? 'Invalid'
                                : null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel(
                          text: 'Female Participants',
                          required: true,
                        ),
                        TextFormField(
                          controller: _femaleController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _fieldDecoration(hintText: '0'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Required';
                            }
                            return int.tryParse(value.trim()) == null
                                ? 'Invalid'
                                : null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({
    required this.text,
    required this.required,
  });

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        required ? '$text *' : text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
      ),
    );
  }
}

class _ImagePickerCard extends StatelessWidget {
  const _ImagePickerCard({
    required this.imageBytes,
    required this.hasError,
    required this.onTap,
    required this.onClear,
  });

  final Uint8List? imageBytes;
  final bool hasError;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        hasError ? AppColors.error : const Color(0xFFD1D5DB);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 184,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageBytes != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(
                    imageBytes!,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: onClear,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Center(
                child: Image.asset(
                  AppAssets.categoryImg,
                  width: 68,
                  height: 68,
                  fit: BoxFit.contain,
                ),
              ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.value,
    required this.formattedText,
    required this.onTap,
    required this.validator,
  });

  final DateTime? value;
  final String? formattedText;
  final VoidCallback? onTap;
  final FormFieldValidator<DateTime> validator;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      initialValue: value,
      validator: validator,
      builder: (field) {
        final hasError = field.hasError;
        final borderColor =
            hasError ? AppColors.error : const Color(0xFFD1D5DB);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor, width: 1.1),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor, width: 1.1),
                  ),
                ),
                child: Text(
                  formattedText ?? 'Select Date',
                  style: TextStyle(
                    fontSize: 15,
                    color: formattedText != null
                        ? AppColors.textPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            if (hasError && field.errorText != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  field.errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
