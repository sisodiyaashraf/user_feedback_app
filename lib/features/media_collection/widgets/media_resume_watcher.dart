import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';

/// Recovers pending camera photos after Activity recreation or cold start.
class MediaResumeWatcher extends StatefulWidget {
  const MediaResumeWatcher({super.key, required this.child});

  final Widget child;

  @override
  State<MediaResumeWatcher> createState() => _MediaResumeWatcherState();
}

class _MediaResumeWatcherState extends State<MediaResumeWatcher>
    with WidgetsBindingObserver {
  Timer? _resumeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dispatchRecovery(clearStalePicking: false);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(milliseconds: 350), () {
      _dispatchRecovery(clearStalePicking: true);
    });
  }

  void _dispatchRecovery({required bool clearStalePicking}) {
    if (!mounted) return;
    try {
      context.read<FeedbackFormBloc>().add(
        MediaLostDataChecked(clearStalePicking: clearStalePicking),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _resumeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
