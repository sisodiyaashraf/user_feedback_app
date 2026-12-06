import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_logger.dart';
import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/form_draft_service.dart';
import '../../../data/services/media_service.dart';
import '../../../data/services/pending_media_storage.dart';
import 'feedback_draft_helper.dart';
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
    PendingMediaStorage? pendingStorage,
  }) : _deviceService = deviceService,
       _feedbackRepository = feedbackRepository,
       _authService = authService,
       _mediaService = mediaService,
       _draftService = draftService,
       _pendingStorage = pendingStorage,
       super(const FeedbackFormState()) {
    on<FeedbackFormStarted>(_onStarted);
    on<UserNameChanged>(_onFieldChanged);
    on<UserEmailChanged>(_onFieldChanged);
    on<UserContactChanged>(_onFieldChanged);
    on<PhoneCountryChanged>(_onFieldChanged);
    on<PhoneNumberChanged>(_onFieldChanged);
    on<CategorySelected>(_onFieldChanged);
    on<BugTitleChanged>(_onFieldChanged);
    on<BugDescriptionChanged>(_onFieldChanged);
    on<FormRouteChanged>(_onRouteChanged);
    on<MediaPickRequested>(_onMediaPickRequested);
    on<MediaLostDataChecked>(_onLostDataChecked);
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
  final PendingMediaStorage? _pendingStorage;
  int _pickGeneration = 0;

  void _emitAndSave(Emitter<FeedbackFormState> emit, FeedbackFormState next) {
    emit(next);
    unawaited(saveDraftFromFormState(_draftService, next, ownerEmail: _authService.currentUserEmail));
  }

  void _onFieldChanged(FeedbackFormEvent event, Emitter<FeedbackFormState> emit) =>
      _emitAndSave(emit, reduceFormFieldEvent(state, event));

  void _onRouteChanged(FormRouteChanged event, Emitter<FeedbackFormState> emit) {
    final safe = FormDraftData.sanitizeRoute(event.route);
    if (safe == state.currentRoute) return;
    _emitAndSave(emit, state.copyWith(currentRoute: safe));
  }

  Future<void> _onStarted(FeedbackFormStarted event, Emitter<FeedbackFormState> emit) async {
    emit(await loadInitialOrResetState(
      current: state,
      deviceService: _deviceService,
      authService: _authService,
      feedbackRepository: _feedbackRepository,
      resetFields: false,
      draftService: _draftService,
      pendingStorage: _pendingStorage,
    ));
  }

  Future<void> _onLostDataChecked(MediaLostDataChecked event, Emitter<FeedbackFormState> emit) async {
    if (event.clearStalePicking && state.isPickingMedia) {
      _pickGeneration++;
      emit(state.copyWith(isPickingMedia: false));
    }
    final next = await recoverLostMediaIntoState(
      readLatestState: () => state,
      mediaService: _mediaService,
    );
    if (next != state) _emitAndSave(emit, next);
  }

  void _onMediaAdded(MediaAdded e, Emitter<FeedbackFormState> emit) {
    if (!state.canAddMoreMedia) return;
    final updated = [...state.mediaItems, e.item];
    AppLogger.form('media added count=${updated.length}');
    _emitAndSave(emit, state.copyWith(mediaItems: updated, clearMediaPickError: true));
  }

  Future<void> _onMediaRemoved(MediaRemoved e, Emitter<FeedbackFormState> emit) async {
    if (e.index < 0 || e.index >= state.mediaItems.length) return;
    final removed = state.mediaItems[e.index];
    final updated = List<MediaItem>.from(state.mediaItems)..removeAt(e.index);
    _emitAndSave(emit, state.copyWith(mediaItems: updated, clearMediaPickError: true));
    await _pendingStorage?.deleteFiles(
      [removed.uri],
      protectedPaths: updated.map((m) => m.uri).toSet(),
    );
  }

  Future<void> _onMediaPickRequested(MediaPickRequested event, Emitter<FeedbackFormState> emit) async {
    if (state.isPickingMedia) return;
    if (!state.canAddMoreMedia) {
      emit(state.copyWith(mediaPickError: 'Maximum ${FeedbackFormState.maxMediaCount} attachments allowed.'));
      return;
    }
    final gen = ++_pickGeneration;
    emit(state.copyWith(isPickingMedia: true, clearMediaPickError: true));
    final next = await pickAndStageMedia(readLatestState: () => state, mediaService: _mediaService, kind: event.kind);
    if (gen != _pickGeneration) return;
    _emitAndSave(emit, next);
  }

  Future<void> _onFeedbackSubmitted(FeedbackSubmitted event, Emitter<FeedbackFormState> emit) async {
    if (state.submissionStatus is SubmissionInProgress) return;
    final nextAttempt = state.attemptCount + 1;
    AppLogger.form('FeedbackSubmitted attempt=$nextAttempt');
    emit(state.copyWith(attemptCount: nextAttempt, submissionStatus: SubmissionInProgress(nextAttempt)));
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
            submissionStatus: SubmissionInProgress(nextAttempt, progressLabel: label, progressValue: progress),
          ));
        }
      },
    );
    if (result.submissionStatus is SubmissionSuccess) {
      await _draftService?.clearDraft();
      await _pendingStorage?.clearAll();
    }
    emit(result);
  }

  Future<void> _onReset(FeedbackFormReset event, Emitter<FeedbackFormState> emit) async {
    if (state.submissionStatus is SubmissionInProgress) return;
    emit(await loadInitialOrResetState(
      current: state,
      deviceService: _deviceService,
      authService: _authService,
      feedbackRepository: _feedbackRepository,
      resetFields: true,
      draftService: _draftService,
      pendingStorage: _pendingStorage,
    ));
  }
}
