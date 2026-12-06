import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:user_feedback_app/core/constants/route_names.dart';
import 'package:user_feedback_app/core/router/app_router.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/form_draft_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/data/services/pending_media_storage.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';

class _MockAuth extends AuthService {
  _MockAuth(this._signedIn, this._email);
  final bool _signedIn;
  final String? _email;

  @override
  bool get isSignedIn => _signedIn;
  @override
  String? get currentUserEmail => _email;
  @override
  Stream<User?> get authStateChanges => const Stream.empty();
}

class _FakeDevice extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'RMX5110';
}

class _FakeRepo implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 0;
  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 0;
  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async => const [];
  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => null;
  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async => 1;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Draft route restore, missing files & orphan cleanup', () {
    late Directory tempDir;
    late FormDraftService draftService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('draft_route_test_');
      draftService = FormDraftService(directoryProvider: () async => tempDir);
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    test('restores only for matching signed-in owner and drops missing pending files', () async {
      final validFile = File(p.join(tempDir.path, 'pending_media', 'ok.jpg'))
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2]);
      final missingPath = p.join(tempDir.path, 'pending_media', 'gone.jpg');

      await draftService.saveDraft(FormDraftData(
        ownerEmail: 'owner@example.com',
        currentRoute: RouteNames.media,
        userName: 'Alex',
        mediaItems: [
          MediaItem(uri: validFile.path, type: MediaType.image),
          MediaItem(uri: missingPath, type: MediaType.image),
        ],
      ));

      expect(await draftService.loadDraftForOwner(null), isNull);
      expect(await draftService.loadDraftForOwner('other@example.com'), isNull);

      final restored = await draftService.loadDraftForOwner('owner@example.com');
      expect(restored, isNotNull);
      expect(restored!.currentRoute, RouteNames.media);
      expect(restored.mediaItems.map((m) => m.uri), [validFile.path]);
    });

    test('cleanup removes orphans older than 7 days while preserving active draft files', () async {
      final now = DateTime(2026, 12, 6, 12, 0);
      final storage = PendingMediaStorage(
        directoryProvider: () async => tempDir,
        nowProvider: () => now,
      );
      final dir = Directory(p.join(tempDir.path, PendingMediaStorage.folderName))..createSync();
      final oldOrphan = File(p.join(dir.path, 'orphan_old.jpg'))..writeAsBytesSync([1]);
      final oldProtected = File(p.join(dir.path, 'draft_keep.jpg'))..writeAsBytesSync([2]);
      final freshOrphan = File(p.join(dir.path, 'orphan_new.jpg'))..writeAsBytesSync([3]);

      await oldOrphan.setLastModified(now.subtract(const Duration(days: 8)));
      await oldProtected.setLastModified(now.subtract(const Duration(days: 10)));
      await freshOrphan.setLastModified(now.subtract(const Duration(days: 2)));

      final deleted = await storage.cleanupOrphanFiles(activeDraftPaths: {oldProtected.path});
      expect(deleted, 1);
      expect(oldOrphan.existsSync(), isFalse);
      expect(oldProtected.existsSync(), isTrue);
      expect(freshOrphan.existsSync(), isTrue);
    });

    testWidgets('AppRouter restores /media for signed-in owner, never /thank-you', (tester) async {
      final auth = _MockAuth(true, 'owner@example.com');
      final router1 = AppRouter(
        authService: auth,
        initialRestoredRoute: RouteNames.media,
      );
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => FeedbackFormBloc(
            deviceService: _FakeDevice(),
            feedbackRepository: _FakeRepo(),
            authService: auth,
            mediaService: MediaService(),
          ),
          child: MaterialApp.router(routerConfig: router1.router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(router1.router.routerDelegate.currentConfiguration.uri.path, RouteNames.media);
      await tester.pumpWidget(const SizedBox.shrink());
      router1.dispose();

      final router2 = AppRouter(
        authService: auth,
        initialRestoredRoute: RouteNames.thankYou,
      );
      expect(
        router2.router.routerDelegate.currentConfiguration.uri.path,
        isNot(RouteNames.thankYou),
      );
      router2.dispose();
    });
  });
}
