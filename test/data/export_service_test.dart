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
    void Function(double progress)? onProgress,
  }) async {
    capturedFileName = fileName;
    capturedMimeType = mimeType;
    capturedBytes = bytes;
    capturedSubFolder = subFolder;
    return SavedMediaStoreFile(
      uri: 'content://media/external/downloads/42',
      displayPath: 'Download/UserFeedback/$fileName',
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

    test('prefers human-readable mediaDisplayPaths over content URIs in CSV', () {
      final entry = FeedbackEntry(
        id: 1,
        ownerEmail: 'owner@example.com',
        userName: 'Alice, Jr.',
        userEmail: 'alice@example.com',
        userContact: '+1-555-0100',
        category: 'UI',
        bugTitle: 'Crash on "Save" button',
        description: 'Step 1: Open app\nStep 2: Tap "Save"',
        deviceModel: 'Google Pixel 8 (Android 14)',
        mediaPaths: const [
          'content://media/external/downloads/10',
          'content://media/external/downloads/11',
        ],
        mediaDisplayPaths: const [
          'Download/UserFeedback/feedback_1700000000_0.jpg',
          'Download/UserFeedback/feedback_1700000000_1.mp4',
        ],
        createdAt: DateTime(2026, 12, 4, 19, 55, 0),
      );

      final content = exportService.buildCsv([entry]);
      expect(content, contains('\r\n'));
      final decoded = csv.decode(content);

      expect(decoded[0], [
        'Device Owner', 'User Details', 'Bug/Issue', 'User Device', 'Description and Media Links',
      ]);
      expect(decoded[1], [
        'owner@example.com',
        'Alice, Jr. | alice@example.com | +1-555-0100',
        '[UI] Crash on "Save" button',
        'Google Pixel 8 (Android 14)',
        'Step 1: Open app\nStep 2: Tap "Save" | '
            'Download/UserFeedback/feedback_1700000000_0.jpg | '
            'Download/UserFeedback/feedback_1700000000_1.mp4',
      ]);
    });

    test('falls back to mediaPaths when mediaDisplayPaths is empty', () {
      final withUriFallback = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Bob',
        userEmail: 'bob@example.com',
        userContact: '',
        bugTitle: 'Minor UI overlap',
        description: '',
        deviceModel: 'Samsung SM-S918B (Android 14)',
        mediaPaths: const ['content://media/1', 'content://media/2'],
        createdAt: DateTime(2026, 12, 4, 20, 0, 0),
      );
      final plain = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Eve',
        userEmail: 'eve@example.com',
        userContact: '999',
        bugTitle: 'Blank screen',
        description: '',
        deviceModel: 'Pixel 7 (Android 14)',
        createdAt: DateTime(2026, 12, 4, 20, 1, 0),
      );

      final decoded = csv.decode(exportService.buildCsv([withUriFallback, plain]));
      expect(decoded[1][1], 'Bob | bob@example.com');
      expect(decoded[1][2], 'Minor UI overlap');
      expect(decoded[1][4], 'content://media/1 | content://media/2');
      expect(decoded[2][4], '');
    });

    test('saves UTF-8 BOM CSV with unicode into Download/UserFeedback', () async {
      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Carol',
        userEmail: 'carol@example.com',
        userContact: '9876543210',
        bugTitle: 'Login spinner',
        description: 'Café — 日本語 🚀 नमस्ते',
        deviceModel: 'RMX5110 (Android 16)',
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
      expect(fakeChannel.capturedSubFolder, 'UserFeedback');

      final parsedRows = csv.decode(utf8.decode(bytes.sublist(3)));
      expect(parsedRows[0], ExportService.csvHeaders);
      expect(parsedRows[1][4], 'Café — 日本語 🚀 नमस्ते');
      expect(location, 'Download/UserFeedback/feedback_export_20261204_200510.csv');
    });

    test('preserves +91 phone numbers in User Details without formula mangling', () {
      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Asha Rao',
        userEmail: 'asha@example.com',
        userContact: '+91 1234567890',
        bugTitle: 'Demo bug',
        description: 'Details',
        deviceModel: 'RMX5110 (Android 16)',
        createdAt: DateTime(2026, 12, 6),
      );
      final decoded = csv.decode(exportService.buildCsv([entry]));
      expect(decoded[1][1], 'Asha Rao | asha@example.com | +91 1234567890');
    });

    test('neutralizes CSV formula injection with quotes, commas, and newlines', () {
      final hostile = [
        FeedbackEntry(
          ownerEmail: 'owner@example.com',
          userName: '=HYPERLINK("http://evil.com","click")',
          userEmail: 'a@example.com',
          userContact: '5551234',
          bugTitle: '+CMD|"/C calc"',
          description: '-2+3, "quote"\nLine2 🚀 नमस्ते दुनिया',
          deviceModel: '@SUM(A1:A2)',
          createdAt: DateTime(2026, 12, 5),
        ),
        FeedbackEntry(
          ownerEmail: 'owner@example.com',
          userName: 'Bob',
          userEmail: 'b@example.com',
          userContact: '5559999',
          bugTitle: '\r+1+1',
          description: '\t=evil',
          deviceModel: 'RMX5110',
          createdAt: DateTime(2026, 12, 5),
        ),
      ];

      final decoded = csv.decode(exportService.buildCsv(hostile));
      expect(decoded[1][1], '\'=HYPERLINK("http://evil.com","click") | a@example.com | 5551234');
      expect(decoded[1][2], '\'+CMD|"/C calc"');
      expect(decoded[1][3], '\'@SUM(A1:A2)');
      expect(decoded[1][4], '\'-2+3, "quote"\nLine2 🚀 नमस्ते दुनिया');
      expect(decoded[2][2], '\'\r+1+1');
      expect(decoded[2][4], '\'\t=evil');
    });
  });
}
