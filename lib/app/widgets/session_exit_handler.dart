import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';

class SessionExitHandler extends StatefulWidget {
  final Widget child;

  const SessionExitHandler({super.key, required this.child});

  @override
  State<SessionExitHandler> createState() => _SessionExitHandlerState();
}

class _SessionExitHandlerState extends State<SessionExitHandler>
    with WidgetsBindingObserver {
  bool _isExiting = false;
  bool _didBackgroundAfterExit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isExiting && state == AppLifecycleState.paused) {
      _didBackgroundAfterExit = true;
      return;
    }

    if (_didBackgroundAfterExit && state == AppLifecycleState.resumed) {
      _didBackgroundAfterExit = false;
      _isExiting = false;
      _clearRestoreRequest();
    }
  }

  Future<void> _clearRestoreRequest() async {
    try {
      await AuthService().clearSessionRestoreRequest();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not clear the pending session restore: $error'),
        ),
      );
    }
  }

  Future<void> _exitApp() async {
    if (_isExiting) return;
    _isExiting = true;

    try {
      await AuthService().requestSessionRestoreOnNextLaunch();
      await SystemNavigator.pop();
    } catch (error) {
      _isExiting = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save your session before closing: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _exitApp();
        }
      },
      child: widget.child,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
