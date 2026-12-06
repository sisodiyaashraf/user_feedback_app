import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/data/country_codes.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/user_details/view/user_details_screen.dart';
import 'package:user_feedback_app/features/user_details/widgets/phone_contact_field.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Realme RMX5110 (Android 16)';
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

  testWidgets('hides device chip, selects country offline, works at 1.3x dark', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final auth = _FakeAuthService();
    final bloc = FeedbackFormBloc(
      deviceService: _FakeDeviceService(),
      feedbackRepository: _FakeRepo(),
      authService: auth,
      mediaService: MediaService(),
    )..add(PhoneCountryChanged(countryByIso('IN')));
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(authService: auth)),
          BlocProvider.value(value: bloc),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const UserDetailsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('RMX5110'), findsNothing);
    expect(find.textContaining('Entries today:'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(InkWell).first).label,
      'Country code, India plus 91',
    );

    await tester.ensureVisible(find.text('+91'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('+91'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField).last, 'United Kingdom');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.widgetWithText(ListTile, 'United Kingdom'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(bloc.state.countryIso, 'GB');
    expect(
      find.descendant(of: find.byType(PhoneContactField), matching: find.text('+44')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
