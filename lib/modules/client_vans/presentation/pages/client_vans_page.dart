import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_empty_view.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_skeleton.dart';

class ClientVansPage extends StatelessWidget {
  const ClientVansPage({
    required this.onSearchTapped,
    this.onChatTapped,
    this.onContractTapped,
    super.key,
  });

  final VoidCallback onSearchTapped;
  final ValueChanged<ClientVan>? onChatTapped;
  final ValueChanged<String>? onContractTapped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ClientVansCubit>();

    return Scaffold(
      backgroundColor: context.palette.surface,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ClientVansCubit, ClientVansState>(
          builder: (context, state) {
            return RefreshIndicator(
              color: context.palette.action,
              onRefresh: cubit.refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                children: [
                  Text(
                    l10n.navVans,
                    style: context.typography.pageTitle.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  switch (state.status) {
                    ClientVansStatus.loading => const ClientVansSkeleton(),
                    ClientVansStatus.loadFailed => VanepErrorView(
                      message: l10n.clientVansLoadError,
                      retryLabel: l10n.clientVansRetry,
                      onRetry: cubit.loadVans,
                    ),
                    ClientVansStatus.loaded when !state.hasVans =>
                      ClientVansEmptyView(onFindVanTapped: onSearchTapped),
                    ClientVansStatus.loaded => _SelectedVanView(
                      vans: state.vans,
                      onSearchTapped: onSearchTapped,
                      onChatTapped: onChatTapped,
                      onContractTapped: onContractTapped,
                    ),
                  },
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A aba mostra uma van por vez; as pílulas no alto trocam de van e levam à
/// busca de outra.
class _SelectedVanView extends StatefulWidget {
  const _SelectedVanView({
    required this.vans,
    required this.onSearchTapped,
    required this.onChatTapped,
    required this.onContractTapped,
  });

  final List<ClientVan> vans;
  final VoidCallback onSearchTapped;
  final ValueChanged<ClientVan>? onChatTapped;
  final ValueChanged<String>? onContractTapped;

  @override
  State<_SelectedVanView> createState() => _SelectedVanViewState();
}

class _SelectedVanViewState extends State<_SelectedVanView> {
  String? selectedToken;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selected = widget.vans.firstWhere(
      (van) => van.token == selectedToken,
      orElse: () => widget.vans.first,
    );
    final onChatTapped = widget.onChatTapped;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final van in widget.vans) ...[
                _VanPill(
                  label: _vanPillLabel(l10n, van),
                  selected: van.token == selected.token,
                  onTap: () => setState(() => selectedToken = van.token),
                ),
                const SizedBox(width: 8),
              ],
              _VanPill(
                label: l10n.clientVansAnotherVanChip,
                icon: Icons.add_rounded,
                selected: false,
                onTap: widget.onSearchTapped,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ClientVanDetailContent(
          key: ValueKey(selected.token),
          van: selected,
          onChatWithDriver: onChatTapped == null
              ? null
              : () => onChatTapped(selected),
          onContractTapped: widget.onContractTapped,
        ),
      ],
    );
  }
}

String _vanPillLabel(AppLocalizations l10n, ClientVan van) {
  final driver = _firstName(van.driver.name);
  final students = van.dependents
      .map((dependent) => _firstName(dependent.name))
      .where((name) => name.isNotEmpty)
      .toList();
  if (students.isEmpty) return driver;
  final studentNames = students.length == 1
      ? students.single
      : l10n.clientVansStudentNamesPair(
          students.take(students.length - 1).join(', '),
          students.last,
        );
  return l10n.clientVansVanPillLabel(driver, studentNames);
}

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

class _VanPill extends StatelessWidget {
  const _VanPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? context.palette.onAction
        : context.palette.textPrimary;
    final icon = this.icon;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? VanepColors.brandNavy : context.palette.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? VanepColors.brandNavy
                : context.palette.inputBorder,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
