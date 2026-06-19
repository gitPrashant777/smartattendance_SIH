import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../screens/security/session_lock_screen.dart';
import '../../viewmodels/app_view_model.dart';
import '../../viewmodels/session_guard_view_model.dart';

class SessionSecurityShell extends StatefulWidget {
  final Widget child;

  const SessionSecurityShell({
    super.key,
    required this.child,
  });

  @override
  State<SessionSecurityShell> createState() => _SessionSecurityShellState();
}

class _SessionSecurityShellState extends State<SessionSecurityShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    context.read<SessionGuardViewModel>().handleLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final session = context.watch<SessionGuardViewModel>();
    final authenticated = app.currentUser != null;

    session.syncAuthState(authenticated: authenticated);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => context.read<SessionGuardViewModel>().recordActivity(),
      onPointerMove: (_) => context.read<SessionGuardViewModel>().recordActivity(),
      onPointerSignal: (_) => context.read<SessionGuardViewModel>().recordActivity(),
      child: Stack(
        children: [
          widget.child,
          if (authenticated && session.locked)
            const Positioned.fill(
              child: SessionLockScreen(),
            ),
        ],
      ),
    );
  }
}
