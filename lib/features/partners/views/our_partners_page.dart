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
    final repository = widget.repository ?? FirestorePartnersRepository();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PartnerSchoolsSheet(repository: repository),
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

class _PartnerSchoolsSheet extends StatefulWidget {
  const _PartnerSchoolsSheet({required this.repository});

  final PartnersRepository repository;

  @override
  State<_PartnerSchoolsSheet> createState() => _PartnerSchoolsSheetState();
}

class _PartnerSchoolsSheetState extends State<_PartnerSchoolsSheet> {
  PartnersStatus _status = PartnersStatus.loading;
  List<PartnerSchool> _schools = const <PartnerSchool>[];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSchools();
  }

  Future<void> _loadSchools() async {
    if (!mounted) return;
    setState(() {
      _status = PartnersStatus.loading;
      _errorMessage = null;
    });

    try {
      final loaded = await widget.repository.fetchPartnerSchools();
      if (!mounted) return;
      setState(() {
        _schools = loaded;
        _status = loaded.isEmpty ? PartnersStatus.empty : PartnersStatus.success;
      });
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _errorMessage =
            message.isEmpty ? 'Unable to load partner schools.' : message;
        _status = PartnersStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (sheetContext, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Partner Schools',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Schools and colleges hosting Peace Clubs & Peer Mediation',
                          style: TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 13.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close, color: AppColors.textPrimary),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _buildBody(scrollController),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(ScrollController scrollController) {
    switch (_status) {
      case PartnersStatus.loading:
        return const LoadingView(message: 'Loading partner schools...');
      case PartnersStatus.error:
        return ErrorView(
          message: _errorMessage ?? 'Unable to load partner schools.',
          onRetry: _loadSchools,
        );
      case PartnersStatus.empty:
        return EmptyView(
          title: 'No partner schools found',
          subtitle: 'Check back later or tap refresh to sync the directory.',
          actionLabel: 'Refresh',
          onAction: _loadSchools,
        );
      case PartnersStatus.success:
        return ListView.separated(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          itemCount: _schools.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final school = _schools[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          school.name,
                          style: const TextStyle(
                            fontFamily: 'Lato',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (school.location.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            school.location,
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              fontSize: 13.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (school.category.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        school.category,
                        style: const TextStyle(
                          fontFamily: 'Lato',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
    }
  }
}
