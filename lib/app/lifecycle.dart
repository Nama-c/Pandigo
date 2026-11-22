import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_providers.dart';
import '../core/time/time_providers.dart';
import '../features/security/presentation/lock_controller.dart';

/// Au retour au premier plan : relit le jour courant (ARCHITECTURE.md §5) et
/// purge la corbeille si ce n'est pas encore fait aujourd'hui (ADR-0006).
/// En quittant puis en revenant : le verrouillage automatique (§3.17).
class AppLifecycleHooks extends ConsumerStatefulWidget {
  const AppLifecycleHooks({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLifecycleHooks> createState() => _AppLifecycleHooksState();
}

class _AppLifecycleHooksState extends ConsumerState<AppLifecycleHooks> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: _onResume,
      onHide: () => ref
          .read(lockControllerProvider.notifier)
          .appLeft(ref.read(clockProvider).now()),
      onShow: () => ref
          .read(lockControllerProvider.notifier)
          .appReturned(ref.read(clockProvider).now()),
    );
  }

  void _onResume() {
    ref.invalidate(todayProvider);
    // Un échec est journalisé par la purge ; l'application continue.
    ref.read(trashPurgeProvider).runIfDue().ignore();
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
