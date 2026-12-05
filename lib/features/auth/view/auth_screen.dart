import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/utils/app_logger.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/login_layout.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String? _errorMessage;
  int _errorShakeCount = 0;
  bool _showSuccessCheck = false;
  Timer? _errorTimer;
  Timer? _navTimer;

  @override
  void dispose() {
    _errorTimer?.cancel();
    _navTimer?.cancel();
    super.dispose();
  }

  void _showError(String message) {
    _errorTimer?.cancel();
    setState(() {
      _showSuccessCheck = false;
      _errorMessage = message;
      _errorShakeCount++;
    });
    _errorTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _errorMessage = null);
    });
  }

  void _clearError() {
    _errorTimer?.cancel();
    if (_errorMessage != null) setState(() => _errorMessage = null);
  }

  void _handleAuthState(BuildContext context, AuthState state) {
    if (!context.mounted) return;
    if (state is Authenticated) {
      _errorTimer?.cancel();
      _navTimer?.cancel();
      setState(() {
        _errorMessage = null;
        _showSuccessCheck = true;
      });
      final delay = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220);
      _navTimer = Timer(delay, () {
        if (!context.mounted) return;
        AppLogger.nav('-> ${RouteNames.userDetails} (auth)');
        context.go(RouteNames.userDetails);
      });
    } else if (state is Unauthenticated) {
      _navTimer?.cancel();
      _clearError();
      if (_showSuccessCheck) setState(() => _showSuccessCheck = false);
    } else if (state is AuthFailure) {
      _showError(state.message);
    }
  }

  void _dispatchSignIn(BuildContext context) {
    _clearError();
    context.read<AuthBloc>().add(const GoogleSignInRequested());
  }

  void _triggerDebugError() {
    if (!kDebugMode) return;
    _showError('Debug preview: Sign-in failed. Please try again.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: _handleAuthState,
        builder: (context, state) {
          return LoginLayout(
            isLoading: state is AuthLoading,
            isSuccess: _showSuccessCheck,
            errorMessage: _errorMessage,
            errorShakeCount: _errorShakeCount,
            onDismissError: _clearError,
            onGoogleTap: () => _dispatchSignIn(context),
            onDebugLongPress: kDebugMode ? _triggerDebugError : null,
          );
        },
      ),
    );
  }
}
