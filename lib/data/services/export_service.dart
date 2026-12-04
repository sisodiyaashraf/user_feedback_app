import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../models/feedback_entry.dart';
import 'media_store_channel.dart';

class ExportService {
  ExportService({MediaStoreChannel? mediaStoreChannel})
    : _mediaStore = mediaStoreChannel ?? MediaStoreChannel();

  static const List<String> csvHeaders = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description',
    'Media Links',
  ];

  final MediaStoreChannel _mediaStore;

  String buildCsv(List<FeedbackEntry> entries) {
    final rows = <List<dynamic>>[
      csvHeaders,
      for (final entry in entries)
        [
          entry.ownerEmail,
          _formatUserDetails(entry),
          entry.bugTitle,
          entry.deviceModel,
          entry.description,
          entry.mediaPaths.join(' | '),
        ],
    ];
    return csv.encode(rows);
  }

  Future<String> exportFeedbackToCsv(
    List<FeedbackEntry> entries, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final formattedTime = DateFormat('yyyyMMdd_HHmmss').format(now);
    final fileName = 'feedback_export_$formattedTime.csv';
    final csvContent = buildCsv(entries);
    // Prepend UTF-8 BOM so Microsoft Excel and Google Sheets both decode UTF-8 cleanly.
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csvContent)]);

    final saved = await _mediaStore.saveToDownloads(
      fileName: fileName,
      mimeType: 'text/csv',
      bytes: bytes,
    );

    return saved.displayPath.isNotEmpty ? saved.displayPath : saved.uri;
  }

  String _formatUserDetails(FeedbackEntry entry) {
    final contactParts = [
      entry.userEmail.trim(),
      entry.userContact.trim(),
    ].where((part) => part.isNotEmpty).join(', ');
    if (contactParts.isEmpty) {
      return entry.userName.trim();
    }
    return '${entry.userName.trim()} ($contactParts)';
  }
}
