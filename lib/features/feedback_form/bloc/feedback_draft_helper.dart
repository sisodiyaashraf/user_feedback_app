import '../../../core/constants/route_names.dart';
import '../../../core/data/country_codes.dart';
import '../../../core/utils/app_logger.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/form_draft_service.dart';
import '../../../data/services/pending_media_storage.dart';
import 'feedback_form_state.dart';
import 'feedback_submission_helper.dart';

Future<FeedbackFormState> loadInitialOrResetState({
  required FeedbackFormState current,
  required DeviceService deviceService,
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
  required bool resetFields,
  FormDraftService? draftService,
  PendingMediaStorage? pendingStorage,
}) async {
  final model = current.deviceModel.isNotEmpty
      ? current.deviceModel
      : await deviceService.getDeviceModel();
  final count = await loadTodayCountForOwner(
    authService: authService,
    feedbackRepository: feedbackRepository,
  );
  final defaultCountry = detectDefaultCountry();
  if (resetFields) {
    await draftService?.clearDraft();
    await pendingStorage?.clearAll();
    AppLogger.form('FeedbackFormReset entriesToday=$count');
    return FeedbackFormState(
      deviceModel: model,
      entriesToday: count,
      countryIso: defaultCountry.iso,
      dialCode: defaultCountry.dialCode,
      attemptCount: current.attemptCount,
    );
  }
  final ownerEmail = authService.currentUserEmail;
  if (draftService != null &&
      ownerEmail != null &&
      ownerEmail.isNotEmpty &&
      _isFormUntouched(current)) {
    final draft = await draftService.loadDraftForOwner(ownerEmail);
    if (draft != null) {
      AppLogger.form('Restored form draft route=${draft.currentRoute}');
      final resolvedIso = draft.countryIso.isNotEmpty
          ? draft.countryIso
          : defaultCountry.iso;
      final resolvedDial = draft.dialCode.isNotEmpty
          ? draft.dialCode
          : countryByIso(resolvedIso).dialCode;
      return current.copyWith(
        deviceModel: model,
        entriesToday: count,
        currentRoute: FormDraftData.sanitizeRoute(draft.currentRoute),
        userName: draft.userName,
        userEmail: draft.userEmail,
        userContact: draft.userContact,
        countryIso: resolvedIso,
        dialCode: resolvedDial,
        phoneNumber: draft.phoneNumber,
        category: draft.category,
        bugTitle: draft.bugTitle,
        description: draft.description,
        mediaItems: draft.mediaItems,
      );
    }
  }
  return current.copyWith(
    deviceModel: model,
    entriesToday: count,
    countryIso: current.countryIso.isNotEmpty
        ? current.countryIso
        : defaultCountry.iso,
    dialCode: current.countryIso.isNotEmpty
        ? current.dialCode
        : defaultCountry.dialCode,
  );
}

Future<void> saveDraftFromFormState(
  FormDraftService? draftService,
  FeedbackFormState next, {
  String? ownerEmail,
}) async {
  if (draftService == null) return;
  await draftService.saveDraft(
    FormDraftData(
      ownerEmail: ownerEmail ?? '',
      currentRoute: FormDraftData.sanitizeRoute(next.currentRoute),
      userName: next.userName,
      userEmail: next.userEmail,
      userContact: next.userContact,
      countryIso: next.countryIso,
      dialCode: next.dialCode,
      phoneNumber: next.phoneNumber,
      category: next.category,
      bugTitle: next.bugTitle,
      description: next.description,
      mediaItems: next.mediaItems,
    ),
  );
}

bool _isFormUntouched(FeedbackFormState state) =>
    state.currentRoute == RouteNames.userDetails &&
    state.userName.isEmpty &&
    state.userEmail.isEmpty &&
    state.userContact.isEmpty &&
    state.phoneNumber.isEmpty &&
    state.category == null &&
    state.bugTitle.isEmpty &&
    state.description.isEmpty &&
    state.mediaItems.isEmpty;
