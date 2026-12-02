import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Category options for the Helpdesk inquiry toggle.
enum HelpdeskType {
  feedback('Feedback'),
  suggestion('Suggestion');

  const HelpdeskType(this.label);
  final String label;
}

/// Helpdesk query submission form matching `helpdeskf.jpeg` and
/// `helpdesks.jpeg`.
class HelpdeskPage extends StatefulWidget {
  const HelpdeskPage({
    super.key,
    this.initialName,
    this.initialPhone,
    this.onSubmit,
  });

  final String? initialName;
  final String? initialPhone;
  final void Function({
    required HelpdeskType type,
    required String fullName,
    required String phoneNumber,
    required String message,
  })? onSubmit;

  @override
  State<HelpdeskPage> createState() => _HelpdeskPageState();
}

class _HelpdeskPageState extends State<HelpdeskPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final TextEditingController _messageController = TextEditingController();

  HelpdeskType _selectedType = HelpdeskType.feedback;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _phoneController = TextEditingController(text: widget.initialPhone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();

    final fullName = _nameController.text.trim();
    final phoneNumber = _phoneController.text.trim();
    final message = _messageController.text.trim();

    widget.onSubmit?.call(
      type: _selectedType,
      fullName: fullName,
      phoneNumber: phoneNumber,
      message: message,
    );

    _messageController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_selectedType.label} submitted. Our team will get back within 48 working hours.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Helpdesk',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Please mention your query here and our team will get back within 48 working hours.',
              style: TextStyle(
                fontFamily: 'Lato',
                fontSize: 15,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: _TypePillButton(
                    label: HelpdeskType.feedback.label,
                    isSelected: _selectedType == HelpdeskType.feedback,
                    onTap: () =>
                        setState(() => _selectedType = HelpdeskType.feedback),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _TypePillButton(
                    label: HelpdeskType.suggestion.label,
                    isSelected: _selectedType == HelpdeskType.suggestion,
                    onTap: () =>
                        setState(() => _selectedType = HelpdeskType.suggestion),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _FieldLabel('Full Name'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter Full Name',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your full name';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Phone Number'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter Phone Number',
              ),
              validator: (value) {
                final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.length < 7) {
                  return 'Please enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Message'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              minLines: 4,
              maxLines: 6,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText: 'Enter Message',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your message';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _handleSubmit,
                child: const Text(
                  'Submit',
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
    );
  }
}

class _TypePillButton extends StatelessWidget {
  const _TypePillButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryBlue : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? null : Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Lato',
              fontSize: 15.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Lato',
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}
