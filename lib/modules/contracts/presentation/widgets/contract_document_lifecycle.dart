import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';

// Holds the automatic reads of the contract while the app is in the
// background, and reads once when it comes back.
class ContractDocumentLifecycle extends StatefulWidget {
  const ContractDocumentLifecycle({required this.child, super.key});

  final Widget child;

  @override
  State<ContractDocumentLifecycle> createState() =>
      ContractDocumentLifecycleState();
}

class ContractDocumentLifecycleState extends State<ContractDocumentLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ContractDetailCubit>();
    switch (state) {
      case AppLifecycleState.resumed:
        cubit.resume();
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        cubit.pause();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
