import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/services/external_link_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/partners/controllers/partners_controller.dart';
import 'package:peace_channel/features/partners/models/partner_model.dart';
import 'package:peace_channel/features/partners/services/partners_repository.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

/// Displays Peace Channel's partner schools link and expandable partner
/// organization cards matching `ourpartner1.jpeg` and `ourpartner2.jpeg`.
class OurPartnersPage extends StatefulWidget {
  const OurPartnersPage({
    super.key,
    this.partners,
    this.repository,
    this.controller,
    this.onViewSchoolsTap,
  });

  /// Optional static partner list override (useful for previews/tests).
  final List<PartnerModel>? partners;
  final PartnersRepository? repository;
  final PartnersController? controller;
  final VoidCallback? onViewSchoolsTap;

  @override
  State<OurPartnersPage> createState() => _OurPartnersPageState();
}

class _OurPartnersPageState extends State<OurPartnersPage> {
  PartnersController? _controller;
  bool _ownsController = false;
  int? _expandedIndex;

  @override
  void initState() {
    super.initState();
    if (widget.partners == null) {
      _ownsController = widget.controller == null;
      _controller = widget.controller ??
          PartnersController(repository: widget.repository);
      _controller!.addListener(_onControllerChanged);
      _controller!.loadPartners();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller?.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _togglePartner(int index) {
    setState(() {
      _expandedIndex = _expandedIndex == index ? null : index;
    });
  }

  void _handleViewSchoolsTap() {
    if (widget.onViewSchoolsTap != null) {
      widget.onViewSchoolsTap!();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Partner Schools'),
        content: const Text(
          'Peace Channel collaborates with partner schools and colleges across '
          'Nagaland and Northeast India through Peace Clubs and Peer Mediation '
          'forums. Full school directory sync is coming soon.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final partnersList = widget.partners;

    return RefreshIndicator(
      color: AppColors.primaryBlue,
      onRefresh: () async {
        if (_controller != null) {
          await _controller!.refresh();
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Our Partners',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Organizations partnered with us to serve the public and join the peace movement',
              style: TextStyle(
                fontFamily: 'Lato',
                fontSize: 15,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            _PartnerSchoolsCard(onTap: _handleViewSchoolsTap),
            const SizedBox(height: 22),
            const Text(
              'List of our partners',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            if (partnersList != null)
              _buildPartnerCards(partnersList)
            else
              _buildControllerBody(),
          ],
        ),
      ),
    );
  }

  Widget _buildControllerBody() {
    final controller = _controller!;
    switch (controller.status) {
      case PartnersStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: LoadingView(message: 'Loading partners...'),
        );
      case PartnersStatus.error:
        return ErrorView(
          message: controller.errorMessage ?? 'Unable to load partners.',
          onRetry: controller.loadPartners,
        );
      case PartnersStatus.empty:
        return EmptyView(
          title: 'No partners found',
          subtitle: 'Pull down to refresh the partner directory.',
          actionLabel: 'Refresh',
          onAction: controller.refresh,
        );
      case PartnersStatus.success:
        return _buildPartnerCards(controller.partners);
    }
  }

  Widget _buildPartnerCards(List<PartnerModel> partners) {
    return Column(
      children: List.generate(partners.length, (index) {
        final partner = partners[index];
        return Padding(
          padding: EdgeInsets.only(
            bottom: index == partners.length - 1 ? 0 : 14,
          ),
          child: _PartnerAccordionCard(
            indexNumber: index + 1,
            partner: partner,
            isExpanded: _expandedIndex == index,
            onTap: () => _togglePartner(index),
          ),
        );
      }),
    );
  }
}

class _PartnerSchoolsCard extends StatelessWidget {
  const _PartnerSchoolsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Image.asset(
                AppAssets.categoryCollege,
                width: 78,
                height: 62,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'List of our partner schools',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerAccordionCard extends StatelessWidget {
  const _PartnerAccordionCard({
    required this.indexNumber,
    required this.partner,
    required this.isExpanded,
    required this.onTap,
  });

  final int indexNumber;
  final PartnerModel partner;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$indexNumber',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          partner.name,
                          style: const TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          partner.location,
                          style: const TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 14,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_double_arrow_down,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partner.description,
                        style: const TextStyle(
                          fontFamily: 'Lato',
                          fontSize: 14.5,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (partner.email.isNotEmpty)
                        _ContactRow(
                          icon: Icons.mail_outline,
                          label: 'Email:',
                          value: partner.email,
                          onTap: () => ExternalLinkService.openEmail(
                            context,
                            partner.email,
                          ),
                        ),
                      if (partner.phone.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _ContactRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone:',
                          value: partner.phone,
                          onTap: () => ExternalLinkService.openPhone(
                            context,
                            partner.phone,
                          ),
                        ),
                      ],
                      if (partner.website.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _ContactRow(
                          icon: Icons.language_outlined,
                          label: 'Website:',
                          value: partner.website,
                          onTap: () => ExternalLinkService.openUrl(
                            context,
                            partner.website,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textPrimary),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Lato',
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Lato',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primaryBlue,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
