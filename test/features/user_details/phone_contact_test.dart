import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/core/data/country_codes.dart';
import 'package:user_feedback_app/core/utils/phone_input_formatter.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/form_draft_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Realme RMX5110 (Android 16)';
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Country codes & phone formatting', () {
    test('detects default country from locale and falls back to India (+91)', () {
      expect(detectDefaultCountry(const Locale('en', 'US')).iso, 'US');
      expect(detectDefaultCountry(const Locale('en', 'US')).dialCode, '+1');
      expect(detectDefaultCountry(const Locale('en', 'ZZ')).iso, 'IN');
      expect(detectDefaultCountry(const Locale('en')).dialCode, '+91');
    });

    test('filters countries by name, iso, and dial code', () {
      expect(filterCountries('india').any((c) => c.iso == 'IN'), isTrue);
      expect(filterCountries('gb').any((c) => c.iso == 'GB'), isTrue);
      expect(filterCountries('+44').any((c) => c.iso == 'GB'), isTrue);
      expect(filterCountries('zzzzzz'), isEmpty);
    });

    test('strips spaces/dashes/matching dial prefix on paste & formats storage', () {
      expect(normalizePhoneInput('+91 98765-43210', '91'), '9876543210');
      expect(normalizePhoneInput('0091 (987) 654-3210', '91'), '9876543210');
      expect(normalizePhoneInput('0000000000', '91'), '0000000000');
      expect(formatContactForStorage('+91', '1234567890'), '+91 1234567890');
    });

    test('draft persists and restores countryIso, dialCode, and phoneNumber', () async {
      final tempDir = await Directory.systemTemp.createTemp('phone_draft_');
      final draft = FormDraftService(directoryProvider: () async => tempDir);
      final db = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      final repo = SqliteFeedbackRepository(databaseService: db);

      final bloc1 = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repo,
        authService: _FakeAuthService(),
        mediaService: MediaService(),
        draftService: draft,
      );
      bloc1
        ..add(PhoneCountryChanged(countryByIso('GB')))
        ..add(const PhoneNumberChanged('1234567890'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc1.state.userContact, '+44 1234567890');
      await bloc1.close();

      final bloc2 = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repo,
        authService: _FakeAuthService(),
        mediaService: MediaService(),
        draftService: draft,
      );
      final restoredFuture = bloc2.stream.firstWhere(
        (s) => s.countryIso == 'GB' && s.phoneNumber == '1234567890',
      );
      bloc2.add(const FeedbackFormStarted());
      await restoredFuture;
      expect(bloc2.state.countryIso, 'GB');
      expect(bloc2.state.dialCode, '+44');
      expect(bloc2.state.phoneNumber, '1234567890');
      expect(bloc2.state.userContact, '+44 1234567890');
      expect(bloc2.state.deviceModel, 'Realme RMX5110 (Android 16)');

      await bloc2.close();
      await db.close();
      await tempDir.delete(recursive: true);
    });
  });
}
