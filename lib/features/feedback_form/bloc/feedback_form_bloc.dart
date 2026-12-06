import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_logger.dart';
import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/form_draft_service.dart';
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
    FormDraftService? draftService,
  }) : _deviceService = deviceService,
       _feedbackRepository = feedbackRepository,
       _authService = authService,
       _mediaService = mediaService,
       _draftService = draftService,
       super(const FeedbackFormState()) {
    on<FeedbackFormStarted>(_onStarted);
    on<UserNameChanged>((e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)));
    on<UserEmailChanged>((e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)));
    on<UserContactChanged>((e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)));
    on<CategorySelected>((e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)));
    on<BugTitleChanged>((e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)));
    on<BugDescriptionChanged>(
      (e, emit) => _emitAndSaveDraft(emit, reduceFormFieldEvent(state, e)),
    );
    on<MediaPickRequested>(_onMediaPickRequested);
    on<MediaAdded>(_onMediaAdded);
    on<MediaRemoved>(_onMediaRemoved);
    on<UserDetailsSubmitted>((_, emit) => emit(runUserDetailsValidation(state)));
    on<BugDescriptionSubmitted>((_, emit) => emit(runBugDescriptionValidation(state)));
    on<FeedbackSubmitted>(_onFeedbackSubmitted);
    on<FeedbackFormReset>(_onReset);
  }

  final DeviceService _deviceService;
  final FeedbackRepository _feedbackRepository;
  final AuthService _authService;
  final MediaService _mediaService;
  final FormDraftService? _draftService;

  void _emitAndSaveDraft(Emitter<FeedbackFormState> emit, FeedbackFormState next) {
    emit(next);
    final draft = FormDraftData(
      userName: next.userName,
      userEmail: next.userEmail,
      userContact: next.userContact,
      category: next.category,
      bugTitle: next.bugTitle,
      description: next.description,
      mediaItems: next.mediaItems,
    );
    unawaited(_draftService?.saveDraft(draft) ?? Future<void>.value());
  }

  Future<void> _onStarted(
    FeedbackFormStarted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(
      await loadInitialOrResetState(
        current: state,
        deviceService: _deviceService,
        authService: _authService,
        feedbackRepository: _feedbackRepository,
        resetFields: false,
        draftService: _draftService,
      ),
    );
  }

  void _onMediaAdded(MediaAdded e, Emitter<FeedbackFormState> emit) {
    if (!state.canAddMoreMedia) return;
    _emitAndSaveDraft(
      emit,
      state.copyWith(mediaItems: [...state.mediaItems, e.item], clearMediaPickError: true),
    );
  }

  void _onMediaRemoved(MediaRemoved e, Emitter<FeedbackFormState> emit) {
    if (e.index < 0 || e.index >= state.mediaItems.length) return;
    final next = List<MediaItem>.from(state.mediaItems)..removeAt(e.index);
    _emitAndSaveDraft(emit, state.copyWith(mediaItems: next, clearMediaPickError: true));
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
    final next = await pickAndStageMedia(
      state: state,
      mediaService: _mediaService,
      kind: event.kind,
    );
    _emitAndSaveDraft(emit, next);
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
    final result = await runFeedbackSubmission(
      state: state,
      attemptNumber: nextAttempt,
      mediaService: _mediaService,
      deviceService: _deviceService,
      authService: _authService,
      feedbackRepository: _feedbackRepository,
      onProgress: (label, progress) {
        if (!emit.isDone) {
          emit(state.copyWith(
            submissionStatus: SubmissionInProgress(
              nextAttempt,
              progressLabel: label,
              progressValue: progress,
            ),
          ));
        }
      },
    );
    if (result.submissionStatus is SubmissionSuccess) {
      await _draftService?.clearDraft();
    }
    emit(result);
  }

  Future<void> _onReset(
    FeedbackFormReset event,
    Emitter<FeedbackFormState> emit,
  ) async {
    if (state.submissionStatus is SubmissionInProgress) {
      AppLogger.form('FeedbackFormReset ignored while submitting');
      return;
    }
    emit(
      await loadInitialOrResetState(
        current: state,
        deviceService: _deviceService,
        authService: _authService,
        feedbackRepository: _feedbackRepository,
        resetFields: true,
        draftService: _draftService,
      ),
    );
  }
}
