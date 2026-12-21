import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_detail_content.dart';

class VanStudentDetailPage extends StatelessWidget {
  const VanStudentDetailPage({required this.vanCaption, super.key});

  final String vanCaption;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<VanStudentDetailCubit>();

    return VanepStudentDetailPage(
      title: firstNameOf(cubit.student.name),
      caption: vanCaption,
      body: BlocBuilder<VanStudentDetailCubit, VanStudentDetailState>(
        builder: (context, state) {
          final detail = state.detail;
          if (detail != null) {
            return VanepStudentDetailBody(
              content: vanStudentDetailContent(l10n, detail),
            );
          }
          return switch (state.status) {
            VanStudentDetailStatus.failed => VanepErrorView(
              message: l10n.vanStudentDetailLoadError,
              retryLabel: l10n.driversRetryButton,
              onRetry: cubit.load,
            ),
            _ => Center(
              child: CircularProgressIndicator(color: context.palette.action),
            ),
          };
        },
      ),
    );
  }
}
