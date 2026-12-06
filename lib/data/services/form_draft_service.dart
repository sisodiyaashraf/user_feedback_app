import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/route_names.dart';
import '../models/media_item.dart';

class FormDraftData {
  const FormDraftData({
    this.ownerEmail = '',
    this.currentRoute = RouteNames.userDetails,
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
    this.countryIso = '',
    this.dialCode = '',
    this.phoneNumber = '',
    this.category,
    this.bugTitle = '',
    this.description = '',
    this.mediaItems = const [],
  });

  final String ownerEmail;
  final String currentRoute;
  final String userName;
  final String userEmail;
  final String userContact;
  final String countryIso;
  final String dialCode;
  final String phoneNumber;
  final String? category;
  final String bugTitle;
  final String description;
  final List<MediaItem> mediaItems;

  static const Set<String> restorableRoutes = {
    RouteNames.userDetails,
    RouteNames.bugDescription,
    RouteNames.media,
  };

  static String sanitizeRoute(String? route) {
    if (route != null && restorableRoutes.contains(route)) return route;
    return RouteNames.userDetails;
  }

  bool get isEmpty =>
      userName.isEmpty &&
      userEmail.isEmpty &&
      userContact.isEmpty &&
      countryIso.isEmpty &&
      phoneNumber.isEmpty &&
      (category == null || category!.isEmpty) &&
      bugTitle.isEmpty &&
      description.isEmpty &&
      mediaItems.isEmpty;

  Set<String> get activeMediaPaths => mediaItems.map((m) => m.uri).toSet();

  Map<String, dynamic> toJson() => {
    'ownerEmail': ownerEmail,
    'currentRoute': sanitizeRoute(currentRoute),
    'userName': userName,
    'userEmail': userEmail,
    'userContact': userContact,
    'countryIso': countryIso,
    'dialCode': dialCode,
    'phoneNumber': phoneNumber,
    'category': category,
    'bugTitle': bugTitle,
    'description': description,
    'mediaItems': mediaItems
        .map((m) => {
          'uri': m.uri,
          'type': m.type.name,
          if (m.displayPath != null) 'displayPath': m.displayPath,
        })
        .toList(),
  };

  factory FormDraftData.fromJson(Map<String, dynamic> json) {
    final rawMedia = (json['mediaItems'] as List<dynamic>?) ?? const [];
    final items = <MediaItem>[];
    for (final raw in rawMedia.whereType<Map<String, dynamic>>()) {
      final uri = raw['uri'] as String? ?? '';
      if (uri.isEmpty) continue;
      if (!uri.startsWith('content://') && !File(uri).existsSync()) continue;
      items.add(MediaItem(
        uri: uri,
        type: MediaType.fromString(raw['type'] as String? ?? 'image'),
        displayPath: raw['displayPath'] as String?,
      ));
    }
    return FormDraftData(
      ownerEmail: json['ownerEmail'] as String? ?? '',
      currentRoute: sanitizeRoute(json['currentRoute'] as String?),
      userName: json['userName'] as String? ?? '',
      userEmail: json['userEmail'] as String? ?? '',
      userContact: json['userContact'] as String? ?? '',
      countryIso: json['countryIso'] as String? ?? '',
      dialCode: json['dialCode'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      category: json['category'] as String?,
      bugTitle: json['bugTitle'] as String? ?? '',
      description: json['description'] as String? ?? '',
      mediaItems: items,
    );
  }
}

class FormDraftService {
  FormDraftService({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const String _fileName = 'feedback_draft.json';
  final Future<Directory> Function() _directoryProvider;

  Future<File?> _draftFile() async {
    try {
      final dir = await _directoryProvider();
      return File(p.join(dir.path, _fileName));
    } catch (_) {
      return null;
    }
  }

  Future<FormDraftData?> loadDraft() async {
    try {
      final file = await _draftFile();
      if (file == null || !await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      final draft = FormDraftData.fromJson(decoded);
      return draft.isEmpty ? null : draft;
    } catch (_) {
      return null;
    }
  }

  Future<FormDraftData?> loadDraftForOwner(String? ownerEmail) async {
    if (ownerEmail == null || ownerEmail.isEmpty) return null;
    final draft = await loadDraft();
    if (draft == null) return null;
    if (draft.ownerEmail.isNotEmpty && draft.ownerEmail != ownerEmail) {
      return null;
    }
    return draft;
  }

  Future<void> saveDraft(FormDraftData draft) async {
    try {
      if (draft.isEmpty) {
        await clearDraft();
        return;
      }
      final file = await _draftFile();
      if (file == null) return;
      await file.writeAsString(jsonEncode(draft.toJson()), flush: true);
    } catch (_) {}
  }

  Future<void> clearDraft() async {
    try {
      final file = await _draftFile();
      if (file != null && await file.exists()) await file.delete();
    } catch (_) {}
  }
}
