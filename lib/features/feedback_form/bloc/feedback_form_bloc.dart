import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_submission_helper.dart';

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
    on<CategorySelected>((e, emit) => emit(state.copyWith(
        category: e.value, errors: state.errors.copyWith(clearCategory: true))));
    on<BugTitleChanged>((e, emit) => emit(state.copyWith(
        bugTitle: e.value, errors: state.errors.copyWith(clearBugTitle: true))));
    on<BugDescriptionChanged>((e, emit) => emit(state.copyWith(
        description: e.value,
        errors: state.errors.copyWith(clearDescription: true))));
    on<MediaPickRequested>(_onMediaPickRequested);
    on<MediaAdded>(_onMediaAdded);
    on<MediaRemoved>(_onMediaRemoved);
    on<UserDetailsSubmitted>(_onUserDetailsSubmitted);
    on<BugDescriptionSubmitted>(_onBugDescriptionSubmitted);
    on<FeedbackSubmitted>(_onFeedbackSubmitted);
    on<FeedbackFormReset>(_onReset);
  }

  final DeviceService _deviceService;
  final FeedbackRepository _feedbackRepository;
  final AuthService _authService;
  final MediaService _mediaService;

  Future<void> _onStarted(
    FeedbackFormStarted event,
    Emitter<FeedbackFormState> emit,
  ) async {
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
        mediaPickError:
            'Maximum ${FeedbackFormState.maxMediaCount} attachments allowed.',
      ));
      return;
    }
    emit(state.copyWith(isPickingMedia: true, clearMediaPickError: true));
    try {
      final item = await pickMediaByKind(_mediaService, event.kind);
      if (item == null) {
        emit(state.copyWith(isPickingMedia: false));
        return;
      }
      emit(state.copyWith(
        isPickingMedia: false,
        mediaItems: List<MediaItem>.from(state.mediaItems)..add(item),
      ));
    } catch (_) {
      emit(state.copyWith(
        isPickingMedia: false,
        mediaPickError: 'Could not access media. Check permissions and try again.',
      ));
    }
  }

  void _onMediaAdded(MediaAdded event, Emitter<FeedbackFormState> emit) {
    if (!state.canAddMoreMedia) return;
    emit(state.copyWith(
      mediaItems: List<MediaItem>.from(state.mediaItems)..add(event.item),
      clearMediaPickError: true,
    ));
  }

  void _onMediaRemoved(MediaRemoved event, Emitter<FeedbackFormState> emit) {
    if (event.index < 0 || event.index >= state.mediaItems.length) return;
    emit(state.copyWith(
      mediaItems: List<MediaItem>.from(state.mediaItems)..removeAt(event.index),
      clearMediaPickError: true,
    ));
  }

  void _onUserDetailsSubmitted(
    UserDetailsSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) {
    final errors = validateUserDetailsStep(state);
    if (errors != null) {
      emit(state.copyWith(errors: errors));
      return;
    }
    emit(state.copyWith(
      errors: state.errors.copyWith(
        clearName: true, clearEmail: true, clearContact: true),
      userDetailsValidTick: state.userDetailsValidTick + 1,
    ));
  }

  void _onBugDescriptionSubmitted(
    BugDescriptionSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) {
    final errors = validateBugDescriptionStep(state);
    if (errors != null) {
      emit(state.copyWith(errors: errors));
      return;
    }
    emit(state.copyWith(
      errors: state.errors.copyWith(
        clearCategory: true, clearBugTitle: true, clearDescription: true),
      bugDescriptionValidTick: state.bugDescriptionValidTick + 1,
    ));
  }

  Future<void> _onFeedbackSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(state.copyWith(
      submissionStatus: FeedbackSubmissionStatus.submitting,
      clearSubmissionError: true,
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
        submissionStatus: FeedbackSubmissionStatus.success,
        lastSavedFeedbackId: result.id,
      ));
    } catch (_) {
      emit(state.copyWith(
        submissionStatus: FeedbackSubmissionStatus.failure,
        submissionError: 'Could not save feedback. Tap Retry to try again.',
      ));
    }
  }

  Future<void> _onReset(
    FeedbackFormReset event,
    Emitter<FeedbackFormState> emit,
  ) async {
    final model = state.deviceModel.isNotEmpty
        ? state.deviceModel
        : await _deviceService.getDeviceModel();
    final count = await loadTodayCountForOwner(
      authService: _authService,
      feedbackRepository: _feedbackRepository,
    );
    emit(FeedbackFormState(deviceModel: model, entriesToday: count));
  }
}
