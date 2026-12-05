import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/app_logger.dart';
import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_media_helper.dart';
import 'feedback_submission_helper.dart';
import 'feedback_validation_helper.dart';

class FeedbackFormBloc extends Bloc<FeedbackFormEvent, FeedbackFormState> {
  FeedbackFormBloc({
    required DeviceService deviceService,
    required FeedbackRepository feedbackRepository,
    required AuthService authService,
    required MediaService mediaService,
  }) : _deviceService = deviceService,
       _feedbackRepository = feedbackRepository,
       _authService = authService,
       _mediaService = mediaService,
       super(const FeedbackFormState()) {
    on<FeedbackFormStarted>(_onStarted);
    on<UserNameChanged>((e, emit) => emit(state.copyWith(
        userName: e.value, errors: state.errors.copyWith(clearName: true))));
    on<UserEmailChanged>((e, emit) => emit(state.copyWith(
        userEmail: e.value, errors: state.errors.copyWith(clearEmail: true))));
    on<UserContactChanged>((e, emit) => emit(state.copyWith(
        userContact: e.value,
        errors: state.errors.copyWith(clearContact: true))));
    on<CategorySelected>((e, emit) {
      AppLogger.form('CategorySelected=${e.value}');
      emit(state.copyWith(
        category: e.value,
        errors: state.errors.copyWith(clearCategory: true),
      ));
    });
    on<BugTitleChanged>((e, emit) => emit(state.copyWith(
        bugTitle: e.value, errors: state.errors.copyWith(clearBugTitle: true))));
    on<BugDescriptionChanged>((e, emit) => emit(state.copyWith(
        description: e.value,
        errors: state.errors.copyWith(clearDescription: true))));
    on<MediaPickRequested>(_onMediaPickRequested);
    on<MediaAdded>((e, emit) {
      if (!state.canAddMoreMedia) return;
      emit(state.copyWith(
          mediaItems: [...state.mediaItems, e.item], clearMediaPickError: true));
    });
    on<MediaRemoved>((e, emit) {
      if (e.index < 0 || e.index >= state.mediaItems.length) return;
      final next = List<MediaItem>.from(state.mediaItems)..removeAt(e.index);
      AppLogger.media('removed index=${e.index} remaining=${next.length}');
      emit(state.copyWith(mediaItems: next, clearMediaPickError: true));
    });
    on<UserDetailsSubmitted>(_onUserDetailsSubmitted);
    on<BugDescriptionSubmitted>(_onBugDescriptionSubmitted);
    on<FeedbackSubmitted>(_onFeedbackSubmitted);
    on<FeedbackFormReset>(_onReset);
  }

  final DeviceService _deviceService;
  final FeedbackRepository _feedbackRepository;
  final AuthService _authService;
  final MediaService _mediaService;

  Future<void> _onStarted(FeedbackFormStarted event, Emitter<FeedbackFormState> emit) async {
    final model = state.deviceModel.isNotEmpty
        ? state.deviceModel
        : await _deviceService.getDeviceModel();
    final count = await loadTodayCountForOwner(
      authService: _authService,
      feedbackRepository: _feedbackRepository,
    );
    emit(state.copyWith(deviceModel: model, entriesToday: count));
  }

  Future<void> _onMediaPickRequested(
    MediaPickRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    if (!state.canAddMoreMedia) {
      emit(state.copyWith(
        mediaPickError: 'Maximum ${FeedbackFormState.maxMediaCount} attachments allowed.',
      ));
      return;
    }
    emit(state.copyWith(isPickingMedia: true, clearMediaPickError: true));
    emit(await pickAndStageMedia(
      state: state,
      mediaService: _mediaService,
      kind: event.kind,
    ));
  }

  void _onUserDetailsSubmitted(UserDetailsSubmitted event, Emitter<FeedbackFormState> emit) {
    final errors = validateUserDetailsStep(state);
    if (errors != null) {
      emit(state.copyWith(errors: errors));
      return;
    }
    AppLogger.form('UserDetailsSubmitted valid');
    emit(state.copyWith(
      errors: state.errors.copyWith(clearName: true, clearEmail: true, clearContact: true),
      userDetailsValidTick: state.userDetailsValidTick + 1,
    ));
  }

  void _onBugDescriptionSubmitted(BugDescriptionSubmitted event, Emitter<FeedbackFormState> emit) {
    final errors = validateBugDescriptionStep(state);
    if (errors != null) {
      emit(state.copyWith(errors: errors));
      return;
    }
    AppLogger.form('BugDescriptionSubmitted category=${state.category}');
    emit(state.copyWith(
      errors: state.errors.copyWith(clearCategory: true, clearBugTitle: true, clearDescription: true),
      bugDescriptionValidTick: state.bugDescriptionValidTick + 1,
    ));
  }

  Future<void> _onFeedbackSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    if (state.submissionStatus is SubmissionInProgress) {
      AppLogger.form('FeedbackSubmitted ignored (already submitting)');
      return;
    }
    final nextAttempt = state.attemptCount + 1;
    AppLogger.form('FeedbackSubmitted attempt=$nextAttempt');
    emit(state.copyWith(
      attemptCount: nextAttempt,
      submissionStatus: SubmissionInProgress(nextAttempt),
    ));
    try {
      final result = await persistFeedbackForm(
        state: state,
        mediaService: _mediaService,
        deviceService: _deviceService,
        authService: _authService,
        feedbackRepository: _feedbackRepository,
      );
      emit(state.copyWith(
        mediaItems: result.savedMedia,
        entriesToday: result.entriesToday,
        submissionStatus: SubmissionSuccess(
          submissionId: result.id,
          attemptNumber: nextAttempt,
          summary: result.summary,
        ),
      ));
    } on AppFailure catch (failure) {
      AppLogger.form('FeedbackSubmitted failure code=${failure.code}');
      emit(state.copyWith(
        submissionStatus: SubmissionFailure(failure: failure, attemptNumber: nextAttempt),
      ));
    } catch (_) {
      const failure = AppFailure('Could not save feedback. Tap Retry to try again.');
      AppLogger.form('FeedbackSubmitted failure code=unexpected');
      emit(state.copyWith(
        submissionStatus: SubmissionFailure(failure: failure, attemptNumber: nextAttempt),
      ));
    }
  }

  Future<void> _onReset(FeedbackFormReset event, Emitter<FeedbackFormState> emit) async {
    if (state.submissionStatus is SubmissionInProgress) {
      AppLogger.form('FeedbackFormReset ignored while submitting');
      return;
    }
    final model = state.deviceModel.isNotEmpty
        ? state.deviceModel
        : await _deviceService.getDeviceModel();
    final count = await loadTodayCountForOwner(
      authService: _authService,
      feedbackRepository: _feedbackRepository,
    );
    AppLogger.form('FeedbackFormReset entriesToday=$count');
    emit(FeedbackFormState(
      deviceModel: model,
      entriesToday: count,
      attemptCount: state.attemptCount,
    ));
  }
}
