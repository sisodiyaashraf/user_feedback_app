import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../../core/utils/app_logger.dart';
import '../models/feedback_entry.dart';
import 'media_store_channel.dart';

class ExportService {
  ExportService({MediaStoreChannel? mediaStoreChannel})
    : _mediaStore = mediaStoreChannel ?? MediaStoreChannel();

  static const String exportSubFolder = 'UserFeedback';

  static const List<String> csvHeaders = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  final MediaStoreChannel _mediaStore;

  String buildCsv(List<FeedbackEntry> entries) {
    final rows = <List<dynamic>>[
      csvHeaders,
      for (final entry in entries)
        [
          _sanitizeCsvCell(entry.ownerEmail),
          _sanitizeCsvCell(_formatUserDetails(entry)),
          _sanitizeCsvCell(_formatBugIssue(entry)),
          _sanitizeCsvCell(entry.deviceModel),
          _sanitizeCsvCell(_formatDescriptionAndMedia(entry)),
        ],
    ];
    return csv.encode(rows);
  }

  String _sanitizeCsvCell(String value) {
    if (value.isEmpty) return value;
    const triggers = ['=', '+', '-', '@', '\t', '\r'];
    if (triggers.any(value.startsWith)) {
      return "'$value";
    }
    return value;
  }

  Future<String> exportFeedbackToCsv(
    List<FeedbackEntry> entries, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final formattedTime = DateFormat('yyyyMMdd_HHmmss').format(now);
    final fileName = 'feedback_export_$formattedTime.csv';
    final csvContent = buildCsv(entries);
    // Prepend UTF-8 BOM so Microsoft Excel and Google Sheets decode UTF-8 cleanly.
    final bytes = Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(csvContent),
    ]);

    final saved = await _mediaStore.saveToDownloads(
      fileName: fileName,
      mimeType: 'text/csv',
      bytes: bytes,
      subFolder: exportSubFolder,
    );

    final location = saved.displayPath.isNotEmpty
        ? saved.displayPath
        : saved.uri;
    AppLogger.export('saved $location rows=${entries.length}');
    return location;
  }

  String _formatUserDetails(FeedbackEntry entry) {
    return [
      entry.userName.trim(),
      entry.userEmail.trim(),
      entry.userContact.trim(),
    ].where((part) => part.isNotEmpty).join(' | ');
  }

  String _formatBugIssue(FeedbackEntry entry) {
    final category = entry.category?.trim();
    if (category != null && category.isNotEmpty) {
      return '[$category] ${entry.bugTitle}';
    }
    return entry.bugTitle;
  }

  String _formatDescriptionAndMedia(FeedbackEntry entry) {
    final links = entry.mediaDisplayPaths.isNotEmpty
        ? entry.mediaDisplayPaths
        : entry.mediaPaths;
    return [
      if (entry.description.isNotEmpty) entry.description,
      ...links,
    ].join(' | ');
  }
}
