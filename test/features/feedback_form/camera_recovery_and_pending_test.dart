import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/core/constants/route_names.dart';
import 'package:user_feedback_app/core/errors/app_failure.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/form_draft_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';
import 'package:user_feedback_app/data/services/pending_media_storage.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_state.dart';

class _FakePicker extends ImagePicker {
  XFile? nextImage;
  XFile? nextVideo;
  LostDataResponse nextLost = LostDataResponse.empty();
  Object? nextError;
  double? lastMaxW;
  double? lastMaxH;
  int? lastQuality;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastMaxW = maxWidth;
    lastMaxH = maxHeight;
    lastQuality = imageQuality;
    if (nextError != null) throw nextError!;
    return nextImage;
  }

  @override
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    if (nextError != null) throw nextError!;
    return nextVideo;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async => nextLost;
}

class _FakeChannel extends MediaStoreChannel {
  NativeCameraResult nextCameraResult = const NativeCameraResult(unsupported: true);
  String? nextLostNativePath;

  @override
  Future<NativeCameraResult> captureCameraImage() async => nextCameraResult;

  @override
  Future<String?> consumeLostCameraCapture() async {
    final path = nextLostNativePath;
    nextLostNativePath = null;
    return path;
  }

  @override
  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
    void Function(double progress)? onProgress,
  }) async => SavedMediaStoreFile(
    uri: 'content://media/external/downloads/1',
    displayPath: 'Download/$subFolder/$fileName',
  );
}

class _FakeAuth extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDevice extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'RMX5110';
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Issue 1 camera pick, pending copy & lost data recovery', () {
    late Directory tempDir;
    late PendingMediaStorage pendingStorage;
    late _FakePicker picker;
    late MediaService mediaService;
    late DatabaseService db;
    late FeedbackFormBloc bloc;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('issue1_test_');
      pendingStorage = PendingMediaStorage(directoryProvider: () async => tempDir);
      picker = _FakePicker();
      mediaService = MediaService(
        picker: picker,
        mediaStoreChannel: _FakeChannel(),
        pendingStorage: pendingStorage,
      );
      db = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      bloc = FeedbackFormBloc(
        deviceService: _FakeDevice(),
        feedbackRepository: SqliteFeedbackRepository(databaseService: db),
        authService: _FakeAuth(),
        mediaService: mediaService,
        draftService: FormDraftService(directoryProvider: () async => tempDir),
        pendingStorage: pendingStorage,
      );
    });

    tearDown(() async {
      await bloc.close();
      await db.close();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('pick sets maxWidth/maxHeight/quality, copies to pending_media, deletes on submit', () async {
      final cacheImg = File(p.join(tempDir.path, 'cam_cache.jpg'))
        ..writeAsBytesSync([1, 2, 3, 4]);
      final cacheVid = File(p.join(tempDir.path, 'vid_cache.mp4'))
        ..writeAsBytesSync(List.filled(1024, 7));

      picker.nextImage = XFile(cacheImg.path);
      final firstPick = bloc.stream.firstWhere(
        (s) => !s.isPickingMedia && s.mediaItems.length == 1,
      );
      bloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await firstPick;

      expect(picker.lastMaxW, 1920);
      expect(picker.lastMaxH, 1920);
      expect(picker.lastQuality, 85);
      expect(bloc.state.mediaItems, hasLength(1));
      final pendingImg = bloc.state.mediaItems.first.uri;
      expect(pendingStorage.isPendingPath(pendingImg), isTrue);
      expect(File(pendingImg).existsSync(), isTrue);

      picker.nextVideo = XFile(cacheVid.path);
      final secondPick = bloc.stream.firstWhere(
        (s) => !s.isPickingMedia && s.mediaItems.length == 2,
      );
      bloc.add(const MediaPickRequested(MediaPickKind.galleryVideo));
      await secondPick;
      expect(bloc.state.mediaItems, hasLength(2));
      expect(File(bloc.state.mediaItems[1].uri).lengthSync(), 1024);

      bloc
        ..add(const UserNameChanged('Alex'))
        ..add(const UserEmailChanged('alex@example.com'))
        ..add(const PhoneNumberChanged('1234567890'))
        ..add(const CategorySelected('Crash'))
        ..add(const BugTitleChanged('Camera issue'))
        ..add(const BugDescriptionChanged('Steps to reproduce bug'))
        ..add(const FeedbackSubmitted());
      await bloc.stream.firstWhere((s) => s.submissionStatus is SubmissionSuccess);

      expect(File(pendingImg).existsSync(), isFalse);
    });

    test('recovers lost camera photo and emits Restored your photo', () async {
      final lost = File(p.join(tempDir.path, 'lost.jpg'))..writeAsBytesSync([9, 8, 7]);
      picker.nextLost = LostDataResponse(file: XFile(lost.path), type: RetrieveType.image);

      final recovered = bloc.stream.firstWhere((s) => s.recoveredMediaTick == 1);
      bloc.add(const MediaLostDataChecked());
      await recovered;

      expect(bloc.state.mediaItems, hasLength(1));
      expect(pendingStorage.isPendingPath(bloc.state.mediaItems.first.uri), isTrue);
      expect(bloc.state.recoveredMediaTick, 1);
      expect(bloc.state.recoveredMediaMessage, 'Restored your photo');
    });

    test('maps permission denied, permanently denied, and cancel cleanly', () async {
      picker.nextError = PlatformException(code: 'camera_access_denied');
      final denied = bloc.stream.firstWhere((s) => !s.isPickingMedia && s.mediaPickError != null);
      bloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await denied;
      expect(bloc.state.mediaPickError, contains('Camera permission was denied'));

      picker.nextError = PlatformException(
        code: 'camera_access_denied',
        message: 'permanently denied',
      );
      final permDenied = bloc.stream.firstWhere((s) => !s.isPickingMedia && s.mediaPickError != null);
      bloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await permDenied;
      expect(bloc.state.mediaPickError, contains('permanently denied'));

      picker.nextError = null;
      picker.nextImage = null;
      final canceled = bloc.stream.firstWhere((s) => !s.isPickingMedia);
      bloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await canceled;
      expect(bloc.state.mediaPickError, isNull);
    });

    test('fileTooLarge throws typed MediaFailure', () async {
      final smallLimit = PendingMediaStorage(
        directoryProvider: () async => tempDir,
        maxFileBytes: 4,
      );
      final big = File(p.join(tempDir.path, 'big.mp4'))..writeAsBytesSync([1, 2, 3, 4, 5]);
      await expectLater(
        () => smallLimit.copyToPending(big.path, MediaType.video),
        throwsA(isA<MediaFailure>().having((e) => e.kind, 'kind', MediaFailureKind.fileTooLarge)),
      );
    });

    test('empty 0-byte capture throws typed MediaFailure', () async {
      final empty = File(p.join(tempDir.path, 'empty.jpg'))..writeAsBytesSync(const []);
      await expectLater(
        () => pendingStorage.copyToPending(empty.path, MediaType.image),
        throwsA(isA<MediaFailure>().having((e) => e.kind, 'kind', MediaFailureKind.copyFailed)),
      );
    });

    test('native Android camera channel stages capture and recovers after resume', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final fakeChannel = _FakeChannel();
      final nativeService = MediaService(
        picker: picker,
        mediaStoreChannel: fakeChannel,
        pendingStorage: pendingStorage,
        useNativeCamera: true,
      );
      final nativeBloc = FeedbackFormBloc(
        deviceService: _FakeDevice(),
        feedbackRepository: SqliteFeedbackRepository(databaseService: db),
        authService: _FakeAuth(),
        mediaService: nativeService,
        draftService: FormDraftService(directoryProvider: () async => tempDir),
        pendingStorage: pendingStorage,
      );
      addTearDown(nativeBloc.close);

      final cap = File(p.join(tempDir.path, 'cam_native.jpg'))..writeAsBytesSync([1, 2, 3]);
      fakeChannel.nextCameraResult = NativeCameraResult(path: cap.path);
      final picked = nativeBloc.stream.firstWhere((s) => !s.isPickingMedia && s.mediaItems.length == 1);
      nativeBloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await picked;
      expect(pendingStorage.isPendingPath(nativeBloc.state.mediaItems.first.uri), isTrue);

      final lostCap = File(p.join(tempDir.path, 'cam_lost.jpg'))..writeAsBytesSync([4, 5, 6]);
      fakeChannel.nextLostNativePath = lostCap.path;
      final restored = nativeBloc.stream.firstWhere((s) => s.recoveredMediaTick == 1);
      nativeBloc.add(const MediaLostDataChecked(clearStalePicking: true));
      await restored;
      expect(nativeBloc.state.mediaItems, hasLength(2));
      expect(nativeBloc.state.recoveredMediaMessage, 'Restored your photo');
    });
  });

  group('Sanitize restorable route', () {
    test('never restores to /thank-you or /login', () {
      expect(FormDraftData.sanitizeRoute(RouteNames.media), RouteNames.media);
      expect(FormDraftData.sanitizeRoute(RouteNames.bugDescription), RouteNames.bugDescription);
      expect(FormDraftData.sanitizeRoute(RouteNames.thankYou), RouteNames.userDetails);
      expect(FormDraftData.sanitizeRoute(RouteNames.login), RouteNames.userDetails);
    });
  });
}
