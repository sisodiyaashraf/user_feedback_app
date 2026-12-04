import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';

class _FakeMediaStoreChannel extends MediaStoreChannel {
  String? capturedFileName;
  String? capturedMimeType;
  Uint8List? capturedBytes;
  String? capturedSubFolder;

  @override
  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
  }) async {
    capturedFileName = fileName;
    capturedMimeType = mimeType;
    capturedBytes = bytes;
    capturedSubFolder = subFolder;
    return SavedMediaStoreFile(
      uri: 'content://media/external/downloads/42',
      displayPath: 'Download/$fileName',
    );
  }
}

void main() {
  group('ExportService', () {
    late _FakeMediaStoreChannel fakeChannel;
    late ExportService exportService;

    setUp(() {
      fakeChannel = _FakeMediaStoreChannel();
      exportService = ExportService(mediaStoreChannel: fakeChannel);
    });

    test('builds CSV with exact column order and escaped characters', () {
      final entry = FeedbackEntry(
        id: 1,
        ownerEmail: 'owner@example.com',
        userName: 'Alice, Jr.',
        userEmail: 'alice@example.com',
        userContact: '+1-555-0100',
        bugTitle: 'Crash on "Save" button',
        description: 'Step 1: Open app\nStep 2: Tap "Save", freezes',
        deviceModel: 'Google Pixel 8 (Android 14)',
        mediaPaths: const [
          'content://media/external/downloads/10',
          'content://media/external/downloads/11',
        ],
        createdAt: DateTime(2026, 12, 4, 19, 55, 0),
      );

      final content = exportService.buildCsv([entry]);
      expect(content, contains('\r\n'));

      final decoded = csv.decode(content);

      expect(decoded, hasLength(2));
      expect(decoded[0], [
        'Device Owner',
        'User Details',
        'Bug/Issue',
        'User Device',
        'Description',
        'Media Links',
      ]);
      expect(decoded[1], [
        'owner@example.com',
        'Alice, Jr. (alice@example.com, +1-555-0100)',
        'Crash on "Save" button',
        'Google Pixel 8 (Android 14)',
        'Step 1: Open app\nStep 2: Tap "Save", freezes',
        'content://media/external/downloads/10 | content://media/external/downloads/11',
      ]);
    });

    test('handles entries without media links', () {
      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Bob',
        userEmail: 'bob@example.com',
        userContact: '',
        bugTitle: 'Minor UI overlap',
        description: 'Label clips in landscape',
        deviceModel: 'Samsung SM-S918B (Android 14)',
        createdAt: DateTime(2026, 12, 4, 20, 0, 0),
      );

      final decoded = csv.decode(exportService.buildCsv([entry]));

      expect(decoded[1][1], 'Bob (bob@example.com)');
      expect(decoded[1][5], '');
    });

    test('saves UTF-8 BOM timestamped CSV into Downloads via MediaStore', () async {
      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Carol',
        userEmail: 'carol@example.com',
        userContact: '9876543210',
        bugTitle: 'Login spinner',
        description: 'Spinner never stops — café test',
        deviceModel: 'OnePlus CPH2449 (Android 13)',
        createdAt: DateTime(2026, 12, 4, 20, 5, 10),
      );

      final location = await exportService.exportFeedbackToCsv(
        [entry],
        timestamp: DateTime(2026, 12, 4, 20, 5, 10),
      );

      final bytes = fakeChannel.capturedBytes!;
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      expect(fakeChannel.capturedFileName, 'feedback_export_20261204_200510.csv');
      expect(fakeChannel.capturedMimeType, 'text/csv');
      expect(fakeChannel.capturedSubFolder, '');

      final decodedText = utf8.decode(bytes.sublist(3));
      final parsedRows = csv.decode(decodedText);
      expect(parsedRows[0], ExportService.csvHeaders);
      expect(parsedRows[1][4], 'Spinner never stops — café test');
      expect(location, 'Download/feedback_export_20261204_200510.csv');
    });
  });
}
