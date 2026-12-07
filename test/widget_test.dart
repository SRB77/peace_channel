import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/features/about/views/about_page.dart';
import 'package:peace_channel/features/auth/controllers/auth_controller.dart';
import 'package:peace_channel/features/auth/models/user_profile.dart';
import 'package:peace_channel/features/auth/services/auth_repository.dart';
import 'package:peace_channel/features/auth/services/version_service.dart';
import 'package:peace_channel/features/auth/views/auth_gate.dart';
import 'package:peace_channel/features/auth/views/login_page.dart';
import 'package:peace_channel/features/auth/views/onboarding_page.dart';
import 'package:peace_channel/features/auth/views/register_page.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/models/event_submission.dart';
import 'package:peace_channel/features/events/models/peace_education_model.dart';
import 'package:peace_channel/features/events/models/research_submission.dart';
import 'package:peace_channel/features/events/models/success_story_submission.dart';
import 'package:peace_channel/features/events/services/event_draft_service.dart';
import 'package:peace_channel/features/events/services/event_repository.dart';
import 'package:peace_channel/features/events/services/peace_education_repository.dart';
import 'package:peace_channel/features/events/services/research_repository.dart';
import 'package:peace_channel/features/events/services/success_story_repository.dart';
import 'package:peace_channel/features/events/views/create_event_form_page.dart';
import 'package:peace_channel/features/events/views/create_event_page.dart';
import 'package:peace_channel/features/events/views/peace_education_page.dart';
import 'package:peace_channel/shared/widgets/image_source_sheet.dart';
import 'package:peace_channel/features/events/views/research_publication_form_page.dart';
import 'package:peace_channel/features/events/views/success_story_form_page.dart';
import 'package:peace_channel/features/helpdesk/services/helpdesk_repository.dart';
import 'package:peace_channel/features/helpdesk/views/helpdesk_page.dart';
import 'package:peace_channel/features/home/controllers/home_controller.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/features/internships/models/internship_application.dart';
import 'package:peace_channel/features/internships/services/internship_repository.dart';
import 'package:peace_channel/features/internships/views/volunteer_page.dart';
import 'package:peace_channel/features/notifications/views/circulars_page.dart';
import 'package:peace_channel/features/partners/models/partner_model.dart';
import 'package:peace_channel/features/partners/services/partners_repository.dart';
import 'package:peace_channel/features/partners/views/our_partners_page.dart';
import 'package:peace_channel/features/profile/views/edit_profile_page.dart';
import 'package:peace_channel/features/profile/views/profile_page.dart';
import 'package:peace_channel/features/sdg/views/un_sdg_page.dart';
import 'package:peace_channel/main.dart';
import 'package:peace_channel/shared/widgets/app_shell.dart';
import 'package:peace_channel/shared/widgets/branded_splash_view.dart';
import 'package:peace_channel/shared/widgets/peace_app_bar.dart';
import 'package:peace_channel/shared/widgets/peace_bottom_nav.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({required this.onFetch, this.onFetchCached});

  Future<List<EventModel>> Function() onFetch;
  Future<List<EventModel>?> Function()? onFetchCached;

  @override
  Future<List<EventModel>> fetchEvents() => onFetch();

  @override
  Future<List<EventModel>?> fetchCachedEvents() =>
      onFetchCached?.call() ?? Future<List<EventModel>?>.value(null);
}

class _FakePaginatedHomeRepository implements PaginatedHomeRepository {
  _FakePaginatedHomeRepository({
    required this.onFetchPage,
  });

  final Future<EventsPage> Function({int limit, Object? startAfter}) onFetchPage;

  @override
  Future<List<EventModel>?> fetchCachedEvents() =>
      Future<List<EventModel>?>.value(null);

  @override
  Future<List<EventModel>> fetchEvents() async {
    final page = await onFetchPage(limit: 10, startAfter: null);
    return page.items;
  }

  @override
  Future<EventsPage> fetchEventsPage({int limit = 10, Object? startAfter}) =>
      onFetchPage(limit: limit, startAfter: startAfter);
}

class _FakeInternshipRepository implements InternshipRepository {
  _FakeInternshipRepository({
    this.prefill = const VolunteerPrefill(),
  });

  final VolunteerPrefill prefill;
  InternshipApplication? lastSubmitted;

  @override
  Future<VolunteerPrefill> loadPrefill() async => prefill;

  @override
  Future<void> submitApplication(InternshipApplication application) async {
    lastSubmitted = application;
  }
}

class _FakeAuthRepository implements AuthRepository {
  final StreamController<String?> _uidController =
      StreamController<String?>.broadcast();
  UserProfile? _currentProfile;

  void emitUid(String? uid) {
    _uidController.add(uid);
  }

  @override
  Stream<String?> authUidChanges() async* {
    yield null;
    yield* _uidController.stream;
  }

  @override
  String? get currentUid => _currentProfile?.uid;

  @override
  Future<UserProfile?> fetchCachedProfile(String uid) async => _currentProfile;

  @override
  Future<UserProfile> fetchProfile(String uid) async {
    return _currentProfile ??
        UserProfile(
          uid: uid,
          fullName: 'Anto',
          email: 'anto@peacechannel.org',
          phone: '9436260435',
          gender: 'Male',
          isActive: true,
          role: 'coordinator',
          isCoordinatorFlag: true,
        );
  }

  @override
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String gender,
    String? avatarPath,
  }) async {
    _currentProfile = UserProfile(
      uid: 'new-uid',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      gender: gender,
      isActive: true,
      role: 'member',
      isCoordinatorFlag: false,
    );
    return _currentProfile!;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    _currentProfile = UserProfile(
      uid: 'uid-1',
      fullName: 'Anto',
      email: email.trim(),
      phone: '9436260435',
      gender: 'Male',
      isActive: true,
      role: 'coordinator',
      isCoordinatorFlag: true,
    );
    return _currentProfile!;
  }

  @override
  Future<UserProfile> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
    required String gender,
  }) async {
    _currentProfile = UserProfile(
      uid: uid,
      fullName: fullName.trim(),
      email: _currentProfile?.email ?? 'anto@peacechannel.org',
      phone: phone.trim(),
      gender: gender,
      isActive: true,
      role: 'coordinator',
      isCoordinatorFlag: true,
    );
    return _currentProfile!;
  }

  @override
  Future<void> signOut() async {
    _currentProfile = null;
  }
}

class _FakePartnersRepository implements PartnersRepository {
  _FakePartnersRepository({required this.onFetch, this.onFetchSchools});

  Future<List<PartnerModel>> Function() onFetch;
  Future<List<PartnerSchool>> Function()? onFetchSchools;

  @override
  Future<List<PartnerModel>> fetchPartners() => onFetch();

  @override
  Future<List<PartnerSchool>> fetchPartnerSchools() =>
      onFetchSchools?.call() ??
      Future<List<PartnerSchool>>.value(PartnerSchool.sampleSchools);
}

class _FakeHelpdeskRepository implements HelpdeskRepository {
  HelpdeskSubmission? lastSubmission;

  @override
  Future<void> submitInquiry(HelpdeskSubmission submission) async {
    lastSubmission = submission;
  }
}

class _FakeVersionService extends VersionService {
  @override
  Future<AppVersionStatus> checkForUpdate() async =>
      const AppVersionStatus(updateAvailable: false);
}

EventModel _sampleEvent({
  String id = 'evt-1',
  String eventName = 'Dimapur Youth Peace Club',
  String eventType = 'Peace Club',
}) {
  return EventModel.fromFirestore(id, <String, dynamic>{
    'eventName': eventName,
    'eventType': eventType,
    'type': 'club',
    'description': 'Interactive dialogue session with student leaders.',
    'district': 'Dimapur',
    'stateName': 'Nagaland',
    'place': 'St. Joseph Hall',
    'startingDate': '2026-05-10T09:00:00Z',
    'endingDate': '2026-05-10T15:00:00Z',
    'male': '18',
    'female': 24,
    'photo': '',
    'created_by': 'uid-1',
    'created_at': '2026-05-01T10:00:00Z',
  });
}

void main() {
  test('EventModel.fromFirestore handles null and mixed legacy types', () {
    final model = EventModel.fromFirestore('legacy-1', <String, dynamic>{
      'eventName': null,
      'eventType': 'Inter Faith Meet',
      'male': '12',
      'female': null,
      'photo': <String>['', 'https://example.com/photo.jpg'],
    });

    expect(model.id, 'legacy-1');
    expect(model.displayTitle, 'Peace Channel Event');
    expect(model.displayCategory, 'Inter Faith Meet');
    expect(model.male, 12);
    expect(model.female, 0);
    expect(model.photo, 'https://example.com/photo.jpg');
    expect(model.locationSummary, 'Location not specified');
  });

  testWidgets(
    'PeaceChannelApp renders PeaceAppBar, PeaceBottomNav, and HomePage states',
    (WidgetTester tester) async {
      final completer = Completer<List<EventModel>>();
      final repo = _FakeHomeRepository(onFetch: () => completer.future);

      await tester.pumpWidget(
        PeaceChannelApp(
          homeTab: HomePage(repository: repo),
        ),
      );

      // Shell chrome & initial loading state.
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);
      expect(find.bySemanticsLabel('PEACE CHANNEL'), findsOneWidget);
      expect(find.text('Donate'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Create Event'), findsOneWidget);
      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('UN SDG'), findsOneWidget);
      expect(find.bySemanticsLabel('Create'), findsOneWidget);
      expect(find.bySemanticsLabel('Volunteer'), findsOneWidget);
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);
      expect(find.byType(LoadingView), findsOneWidget);

      // Resolve with populated events -> success state.
      completer.complete(<EventModel>[
        _sampleEvent(
          id: '1',
          eventName: 'Dimapur Youth Dialogue',
          eventType: 'Peace Club',
        ),
        _sampleEvent(
          id: '2',
          eventName: 'Kohima Interfaith Meet',
          eventType: 'Inter Faith Meet',
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('Dimapur Youth Dialogue (club)'), findsOneWidget);

      // Tap event card to open Event Detail modal sheet.
      await tester.tap(find.text('Dimapur Youth Dialogue (club)'));
      await tester.pumpAndSettle();
      expect(find.text('About this event'), findsOneWidget);
      expect(
        find.text('Interactive dialogue session with student leaders.'),
        findsOneWidget,
      );

      // Close modal sheet, toggle search, and filter events.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kohima');
      await tester.pumpAndSettle();

      expect(find.text('Dimapur Youth Dialogue (club)'), findsNothing);
      expect(find.text('Kohima Interfaith Meet (club)'), findsOneWidget);

      // Switch to UN SDG tab and verify static UN SDG page renders.
      await tester.tap(find.bySemanticsLabel('UN SDG'));
      await tester.pumpAndSettle();
      expect(find.byType(UnSdgPage), findsOneWidget);
      expect(find.text('UN SDG & Peace Channel'), findsOneWidget);
      expect(
        find.bySemanticsLabel('SDG 16: Peace, Justice and Strong Institutions'),
        findsOneWidget,
      );
    },
  );

  testWidgets('HomePage renders EmptyView when repository returns no events', (
    WidgetTester tester,
  ) async {
    final repo = _FakeHomeRepository(
      onFetch: () async => <EventModel>[],
    );

    await tester.pumpWidget(
      PeaceChannelApp(
        homeTab: HomePage(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text('No events yet'), findsOneWidget);
  });

  testWidgets('HomePage renders ErrorView and recovers on Retry', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final repo = _FakeHomeRepository(
      onFetch: () async {
        if (shouldFail) {
          throw Exception('Network unavailable');
        }
        return <EventModel>[_sampleEvent()];
      },
    );

    await tester.pumpWidget(
      PeaceChannelApp(
        homeTab: HomePage(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Network unavailable'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Dimapur Youth Peace Club'), findsOneWidget);
  });

  test('InternshipApplication.toFirestore uses exact legacy field keys', () {
    const app = InternshipApplication(
      interestArea: 'Peace Club',
      fullName: 'Chandan',
      email: 'chandan@example.com',
      phone: '9692731485',
      address: 'Dimapur, Nagaland',
      competency: 'Community Mobilization',
      education: 'Graduate',
      duration: '30',
      createdBy: 'uid-123',
    );

    final map = app.toFirestore(now: DateTime(2026, 12, 1));
    expect(map['interestArea'], 'Peace Club');
    expect(map['fullName'], 'Chandan');
    expect(map['email'], 'chandan@example.com');
    expect(map['phone'], '9692731485');
    expect(map['address'], 'Dimapur, Nagaland');
    expect(map['competency'], 'Community Mobilization');
    expect(map['education'], 'Graduate');
    expect(map['duration'], '30');
    expect(map['created_by'], 'uid-123');
    expect(map['created_at'], '1st December, 2026');
  });

  testWidgets(
    'VolunteerPage prefills profile, validates required fields, and submits',
    (WidgetTester tester) async {
      final repo = _FakeInternshipRepository(
        prefill: const VolunteerPrefill(
          uid: 'uid-42',
          fullName: 'Chandan',
          email: 'chandan@example.com',
          phone: '9692731485',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VolunteerPage(repository: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Volunteer & Internships'), findsOneWidget);
      expect(find.text('Chandan'), findsOneWidget);
      expect(find.text('chandan@example.com'), findsOneWidget);
      expect(find.text('9692731485'), findsOneWidget);

      // Submit empty form -> validation errors appear, repository not called.
      await tester.ensureVisible(find.text('Apply Internship'));
      await tester.tap(find.text('Apply Internship'));
      await tester.pumpAndSettle();
      expect(find.text('Please select an Area of Interest'), findsOneWidget);
      expect(repo.lastSubmitted, isNull);

      // Select Area of Interest and fill remaining required fields.
      final dropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peace Club').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Address'),
        'Dimapur, Nagaland',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Area of Competency'),
        'Youth Facilitation',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Education Background'),
        'Graduate',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Total Internship / Volunteer Duration',
        ),
        '30',
      );

      await tester.ensureVisible(find.text('Apply Internship'));
      await tester.tap(find.text('Apply Internship'));
      await tester.pumpAndSettle();

      expect(repo.lastSubmitted, isNotNull);
      expect(repo.lastSubmitted!.interestArea, 'Peace Club');
      expect(repo.lastSubmitted!.duration, '30');
      expect(
        find.text('Internship application submitted successfully!'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Tab 2 CreateEventPage renders 11 categories and filters via search',
    (WidgetTester tester) async {
      final repo = _FakeHomeRepository(
        onFetch: () async => <EventModel>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            homeTab: HomePage(repository: repo),
            isCoordinator: true,
            partnersRepository: _FakePartnersRepository(
              onFetch: () async => PartnerModel.samplePartners,
            ),
            helpdeskRepository: _FakeHelpdeskRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Create'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateEventPage), findsOneWidget);
      expect(find.text('Choose Event Type'), findsOneWidget);
      expect(EventCategory.all.length, 11);

      final pageScrollable = find
          .descendant(
            of: find.byType(CreateEventPage),
            matching: find.byType(Scrollable),
          )
          .first;

      for (final category in EventCategory.all) {
        final labelFinder = find.text(category.title);
        await tester.scrollUntilVisible(
          labelFinder,
          200,
          scrollable: pageScrollable,
        );
        expect(labelFinder, findsOneWidget);
      }

      // Filter via search field.
      final searchField = find.descendant(
        of: find.byType(CreateEventPage),
        matching: find.byType(TextField),
      );
      await tester.scrollUntilVisible(
        searchField,
        -200,
        scrollable: pageScrollable,
      );
      await tester.enterText(searchField, 'Retreat');
      await tester.pumpAndSettle();

      expect(find.text('Peace Retreat'), findsOneWidget);
      expect(find.text('Peace Club'), findsNothing);
    },
  );

  testWidgets(
    'Tab 4 ProfilePage navigates to sub-pages with persistent shell and tests Helpdesk',
    (WidgetTester tester) async {
      final repo = _FakeHomeRepository(
        onFetch: () async => <EventModel>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            homeTab: HomePage(repository: repo),
            isCoordinator: true,
            partnersRepository: _FakePartnersRepository(
              onFetch: () async => PartnerModel.samplePartners,
            ),
            helpdeskRepository: _FakeHelpdeskRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Profile tab.
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      // Navigate to EditProfilePage and pop back via Profile tab re-tap.
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);

      // Navigate to OurPartnersPage and pop back.
      await tester.tap(find.text('Our Partners'));
      await tester.pumpAndSettle();
      expect(find.byType(OurPartnersPage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      // Navigate to AboutPage and pop back.
      await tester.tap(find.text('About Peace Channel'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);
      expect(find.text('Peace Channel Movement'), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      // Navigate to HelpdeskPage and test toggle + validation.
      await tester.tap(find.text('Helpdesk / Support'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpdeskPage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      // Prefilled name/phone; empty message triggers validation error.
      expect(find.text('Chandan'), findsOneWidget);
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your message'), findsOneWidget);

      // Toggle to Suggestion, fill valid values, and submit.
      await tester.ensureVisible(find.text('Suggestion'));
      await tester.tap(find.text('Suggestion'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Full Name'),
        'Chandan',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Phone Number'),
        '9692731485',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Message'),
        'Add dark mode option.',
      );

      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Suggestion submitted. Our team will get back within 48 working hours.',
        ),
        findsOneWidget,
      );
    },
  );

  test('UserProfile.fromFirestore handles legacy roles safely', () {
    final legacyActive = UserProfile.fromFirestore('u1', <String, dynamic>{
      'fullName': 'Anto',
      'email': 'anto@example.com',
      'phone': '9436260435',
      'isActive': true,
    });
    expect(legacyActive.isCoordinator, isTrue);
    expect(legacyActive.firstName, 'Anto');
    expect(legacyActive.formattedPhone, '+91-9436260435');

    final member = UserProfile.fromFirestore('u2', <String, dynamic>{
      'fullName': 'Chandan Kumar',
      'isActive': true,
      'role': 'member',
    });
    expect(member.isCoordinator, isFalse);
    expect(member.firstName, 'Chandan');
  });

  testWidgets(
    'AuthGate flows from Onboarding -> Login -> Register -> Authenticated Shell',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository();
      final authController = AuthController(repository: authRepo);

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authController: authController,
            versionService: _FakeVersionService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding Page 1 -> Page 2 -> LoginPage.
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.text('Create Events'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pumpAndSettle();
      expect(find.text('Manage Events'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);

      // Navigate to RegisterPage and back.
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      // Sign in -> transitions to PeaceAppBar/PeaceBottomNav shell.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email ID'),
        'anto@peacechannel.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);
    },
  );

  test('PartnerModel.fromFirestore and HelpdeskSubmission.toFirestore work safely', () {
    final partner = PartnerModel.fromFirestore('p1', <String, dynamic>{
      'name': 'BGSS',
      'location': 'Bongaigaon',
      'description': 'Partner NGO',
      'email': 'bgss@example.com',
      'phone': '8812901901',
      'website': 'https://peacechannel.in',
    });
    expect(partner.id, 'p1');
    expect(partner.website, 'https://peacechannel.in');

    const submission = HelpdeskSubmission(
      type: 'Feedback',
      name: 'Anto',
      phone: '9436260435',
      message: 'Great initiative!',
      email: 'anto@example.com',
    );
    final doc = submission.toFirestore(now: DateTime(2026, 12, 2));
    expect(doc['type'], 'Feedback');
    expect(doc['added_on'], '2nd December, 2026');
    expect(doc['email'], 'anto@example.com');
  });

  testWidgets('OurPartnersPage handles loading, error+retry, and Firestore data', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final repo = _FakePartnersRepository(
      onFetch: () async {
        if (shouldFail) throw Exception('Network error');
        return <PartnerModel>[PartnerModel.samplePartners.first];
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OurPartnersPage(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);
    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Bongaigaon Gana Seva Society'), findsOneWidget);
  });

  testWidgets('HelpdeskPage submits asynchronously via HelpdeskRepository', (
    WidgetTester tester,
  ) async {
    final repo = _FakeHelpdeskRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HelpdeskPage(
            initialName: 'Anto',
            initialPhone: '9436260435',
            initialEmail: 'anto@example.com',
            repository: repo,
          ),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter Message'),
      'Testing live submission',
    );
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(repo.lastSubmission, isNotNull);
    expect(repo.lastSubmission!.message, 'Testing live submission');
    expect(repo.lastSubmission!.email, 'anto@example.com');
  });

  testWidgets(
    'BrandedSplashView renders AppAssets.splash and triggers onAnimationComplete',
    (WidgetTester tester) async {
      var animationCompleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: BrandedSplashView(
            onAnimationComplete: () => animationCompleted = true,
          ),
        ),
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final imageWidget = tester.widget<Image>(imageFinder);
      expect(
        imageWidget.image,
        equals(const AssetImage(AppAssets.splash)),
      );
      expect(animationCompleted, isFalse);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(animationCompleted, isTrue);
    },
  );

  testWidgets(
    'HomeController displays cached events immediately before server refresh completes',
    (WidgetTester tester) async {
      final serverCompleter = Completer<List<EventModel>>();
      final repo = _FakeHomeRepository(
        onFetchCached: () async => <EventModel>[
          _sampleEvent(
            id: 'cached-1',
            eventName: 'Dimapur Cached Event',
            eventType: 'Peace Club',
          ),
        ],
        onFetch: () => serverCompleter.future,
      );
      final controller = HomeController(repository: repo);

      await tester.pumpWidget(
        PeaceChannelApp(
          homeTab: HomePage(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(controller.status, HomeStatus.success);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('Dimapur Cached Event (club)'), findsOneWidget);

      serverCompleter.complete(<EventModel>[
        _sampleEvent(
          id: 'server-1',
          eventName: 'Kohima Server Event',
          eventType: 'Peace Club',
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Kohima Server Event (club)'), findsOneWidget);
      expect(find.text('Dimapur Cached Event (club)'), findsNothing);
    },
  );

  testWidgets(
    'AuthGate shows BrandedSplashView instead of LoadingView and transitions smoothly to Login/Shell',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authRepository: authRepo,
            versionService: _FakeVersionService(),
            initializeFirebase: () async => true,
            skipOnboarding: true,
          ),
        ),
      );

      // Frame 1: BrandedSplashView is shown immediately, never LoadingView.
      expect(find.byType(BrandedSplashView), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('Starting Peace Channel...'), findsNothing);

      // Let precache + splash animation (900ms) and AnimatedSwitcher (300ms) settle.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(BrandedSplashView), findsNothing);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);

      // Emit authenticated uid -> transitions smoothly into AppShell.
      authRepo.emitUid('uid-1');
      await tester.pumpAndSettle();

      expect(find.byType(LoadingView), findsNothing);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);
    },
  );

  test('EventSubmission.toFirestore uses exact Firestore event keys', () {
    final start = DateTime(2026, 5, 10);
    final end = DateTime(2026, 5, 11);
    final submission = EventSubmission(
      eventType: 'Workshop',
      type: 'Peace Club',
      eventName: 'Youth Peace Workshop',
      description: 'Interactive peacebuilding session',
      startingDate: start,
      endingDate: end,
      stateName: 'Nagaland',
      district: 'Dimapur',
      place: 'NEISSR Auditorium',
      male: 24,
      female: 31,
      photo: 'https://example.com/photo.jpg',
      createdBy: 'uid-42',
    );

    final map = submission.toFirestore(createdAt: 'server_ts');
    expect(map['eventName'], 'Youth Peace Workshop');
    expect(map['eventType'], 'Workshop');
    expect(map['type'], 'Peace Club');
    expect(map['description'], 'Interactive peacebuilding session');
    expect((map['startingDate'] as Timestamp).toDate(), start);
    expect((map['endingDate'] as Timestamp).toDate(), end);
    expect(map['stateName'], 'Nagaland');
    expect(map['district'], 'Dimapur');
    expect(map['place'], 'NEISSR Auditorium');
    expect(map['male'], 24);
    expect(map['female'], 31);
    expect(map['photo'], 'https://example.com/photo.jpg');
    expect(map['created_by'], 'uid-42');
    expect(map['created_at'], 'server_ts');
  });

  test('EventCategory.usesStandardEventForm matches the 8 standard categories', () {
    final standardTitles = EventCategory.all
        .where((c) => c.usesStandardEventForm)
        .map((c) => c.title)
        .toList();
    expect(standardTitles, <String>[
      'Peace Club',
      'Inter Faith Meet',
      'Peer Mediation',
      'Peace Retreat',
      'Peace Knit',
      'Women Peace Builders',
      'Teachers For Peace',
      'Peace Villages',
    ]);
  });

  testWidgets(
    'CreateEventPage opens CreateEventFormPage and submits photo + form fields',
    (WidgetTester tester) async {
      final repo = _FakeEventRepository();
      final png1x1 = Uint8List.fromList(<int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateEventFormPage(
              category: EventCategory.all.first,
              repository: repo,
              onPickImage: (_) async =>
                  PickedEventImage(bytes: png1x1, extension: 'png'),
            ),
          ),
        ),
      );

      // Submitting empty form blocks and surfaces photo required error.
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Event photo is required.'), findsOneWidget);
      expect(repo.lastSubmission, isNull);

      // Pick photo via camera/gallery bottom sheet.
      final imagePickerIcon = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == AppAssets.categoryImg,
      );
      await tester.ensureVisible(imagePickerIcon);
      await tester.tap(imagePickerIcon);
      await tester.pumpAndSettle();
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);
      await tester.tap(find.text('Choose from Gallery'));
      await tester.pumpAndSettle();

      // Fill text fields.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Event Type'),
        'Training',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Event Name'),
        'Dimapur Peace Club Meet',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Event Description'),
        'Annual club orientation for students.',
      );

      // Pick start date and end date via calendar picker.
      final selectDateButtons = find.text('Select Date');
      await tester.ensureVisible(selectDateButtons.first);
      await tester.tap(selectDateButtons.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Select Date').first);
      await tester.tap(find.text('Select Date').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Select District (Nagaland is preselected).
      final districtDropdown = find.byType(DropdownButtonFormField<String>).last;
      await tester.ensureVisible(districtDropdown);
      await tester.tap(districtDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dimapur').last);
      await tester.pumpAndSettle();

      // Fill Venue and participant counts.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Venue'),
        'Peace Centre Dimapur',
      );
      final maleField = find.byType(TextFormField).at(4);
      final femaleField = find.byType(TextFormField).at(5);
      await tester.enterText(maleField, '18');
      await tester.enterText(femaleField, '22');

      // Submit form.
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(repo.lastSubmission, isNotNull);
      expect(repo.lastSubmission!.type, 'Peace Club');
      expect(repo.lastSubmission!.eventType, 'Training');
      expect(repo.lastSubmission!.eventName, 'Dimapur Peace Club Meet');
      expect(repo.lastSubmission!.stateName, 'Nagaland');
      expect(repo.lastSubmission!.district, 'Dimapur');
      expect(repo.lastSubmission!.place, 'Peace Centre Dimapur');
      expect(repo.lastSubmission!.male, 18);
      expect(repo.lastSubmission!.female, 22);
      expect(repo.lastImageBytes, isNotNull);
      expect(repo.lastImageExtension, 'png');
    },
  );

  test(
    'EventDraft toJson/fromJson and EventDraftService save/load/clear round-trip',
    () async {
      await EventDraftService.clearDraft();
      expect(await EventDraftService.loadDraft(), isNull);

      final start = DateTime(2026, 6, 1, 9, 30);
      final end = DateTime(2026, 6, 2, 16, 0);
      final draft = EventDraft(
        categoryId: 'peace_club',
        eventType: 'Workshop',
        eventName: 'Kohima Youth Meet',
        description: 'Peacebuilding dialogue for youth leaders.',
        startingDate: start,
        endingDate: end,
        stateName: 'Nagaland',
        district: 'Kohima',
        place: 'NEISSR Hall',
        male: '15',
        female: '20',
      );

      final decoded = EventDraft.fromJson(draft.toJson());
      expect(decoded.categoryId, 'peace_club');
      expect(decoded.eventType, 'Workshop');
      expect(decoded.eventName, 'Kohima Youth Meet');
      expect(decoded.description, 'Peacebuilding dialogue for youth leaders.');
      expect(decoded.startingDate, start);
      expect(decoded.endingDate, end);
      expect(decoded.stateName, 'Nagaland');
      expect(decoded.district, 'Kohima');
      expect(decoded.place, 'NEISSR Hall');
      expect(decoded.male, '15');
      expect(decoded.female, '20');

      await EventDraftService.saveDraft(draft);
      final loaded = await EventDraftService.loadDraft();
      expect(loaded, isNotNull);
      expect(loaded!.categoryId, 'peace_club');
      expect(loaded.eventName, 'Kohima Youth Meet');
      expect(loaded.startingDate, start);
      expect(loaded.endingDate, end);
      expect(loaded.district, 'Kohima');

      await EventDraftService.clearDraft();
      expect(await EventDraftService.loadDraft(), isNull);
    },
  );

  testWidgets(
    'AppShell PopScope pops nested navigators, switches to Home, and shows exit prompt on Home root',
    (WidgetTester tester) async {
      final repo = _FakeHomeRepository(
        onFetch: () async => <EventModel>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            homeTab: HomePage(repository: repo),
            isCoordinator: true,
            partnersRepository: _FakePartnersRepository(
              onFetch: () async => PartnerModel.samplePartners,
            ),
            helpdeskRepository: _FakeHelpdeskRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Profile -> AboutPage: system back pops nested navigator to ProfilePage.
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      await tester.ensureVisible(find.text('About Peace Channel'));
      await tester.tap(find.text('About Peace Channel'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);

      await WidgetsBinding.instance.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);

      // 2. Create Event -> CreateEventFormPage: system back pops back to CreateEventPage.
      await tester.tap(find.bySemanticsLabel('Create'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateEventPage), findsOneWidget);

      await tester.tap(find.text('Peace Club'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateEventFormPage), findsOneWidget);

      await WidgetsBinding.instance.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CreateEventFormPage), findsNothing);
      expect(find.byType(CreateEventPage), findsOneWidget);

      // 3. Non-Home tab (UN SDG): system back switches to Home (tab 0).
      await tester.tap(find.bySemanticsLabel('UN SDG'));
      await tester.pumpAndSettle();
      expect(find.byType(UnSdgPage), findsOneWidget);

      await WidgetsBinding.instance.handlePopRoute();
      await tester.pumpAndSettle();
      final nav = tester.widget<PeaceBottomNav>(find.byType(PeaceBottomNav));
      expect(nav.currentIndex, 0);
      expect(find.byType(HomePage), findsOneWidget);

      // 4. Home tab root: first system back shows double-back exit SnackBar.
      await WidgetsBinding.instance.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthGate RegisterPage back navigation returns to LoginPage',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authRepository: authRepo,
            versionService: _FakeVersionService(),
            initializeFirebase: () async => true,
            skipOnboarding: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);

      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);

      await WidgetsBinding.instance.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
    },
  );

  testWidgets(
    'showImageSourceSheet renders Take Photo and Choose from Gallery',
    (WidgetTester tester) async {
      ImageSource? pickedSource;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  pickedSource = await showImageSourceSheet(context);
                },
                child: const Text('Pick Image'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pick Image'));
      await tester.pumpAndSettle();

      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);

      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();

      expect(pickedSource, ImageSource.camera);
    },
  );

  testWidgets(
    'RegisterPage avatar tap opens native camera and gallery image picker sheet',
    (WidgetTester tester) async {
      final authController = AuthController(
        repository: _FakeAuthRepository(),
      );
      addTearDown(authController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: RegisterPage(
            controller: authController,
            onBackToLogin: () {},
          ),
        ),
      );

      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == AppAssets.categoryImg,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);
    },
  );

  testWidgets(
    'PeaceAppBar shows notification count badge only when count > 0',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PeaceAppBar(notificationCount: 0),
          ),
        ),
      );
      expect(find.text('0'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PeaceAppBar(notificationCount: 5),
          ),
        ),
      );
      expect(find.text('5'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PeaceAppBar(notificationCount: 120),
          ),
        ),
      );
      expect(find.text('99+'), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping AppBar notification bell opens CircularsPage and Back returns to Home',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AppShell(
            homeTab: Center(child: Text('Mock Home Feed')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mock Home Feed'), findsOneWidget);
      expect(find.byType(CircularsPage), findsNothing);

      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(CircularsPage), findsOneWidget);
      expect(find.text('Circulars'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(CircularsPage), findsNothing);
      expect(find.text('Mock Home Feed'), findsOneWidget);
    },
  );

  test('ResearchSubmission.toFirestore uses exact researches schema keys', () {
    const submission = ResearchSubmission(
      serialNumber: 'PC-2026-01',
      researchTitle: 'Youth Dialogue in Nagaland',
      bookName: 'Journal of Peace Studies',
      authorName: 'Dr. C. P. Anto',
      publishedBy: 'NEISSR Press',
      yearOfPublication: '2026',
      createdBy: 'uid-99',
    );

    final map = submission.toFirestore(createdAt: 'ts');
    expect(map['serialNumber'], 'PC-2026-01');
    expect(map['researchTitle'], 'Youth Dialogue in Nagaland');
    expect(map['bookName'], 'Journal of Peace Studies');
    expect(map['authorName'], 'Dr. C. P. Anto');
    expect(map['publishedBy'], 'NEISSR Press');
    expect(map['yearOfPublication'], '2026');
    expect(map['created_by'], 'uid-99');
    expect(map['created_at'], 'ts');
  });

  testWidgets(
    'CreateEventPage opens ResearchPublicationFormPage and submits valid fields',
    (WidgetTester tester) async {
      final repo = _FakeResearchRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateEventPage(researchRepository: repo),
          ),
        ),
      );

      final researchTile = find.text('Research & Publications');
      await tester.scrollUntilVisible(
        researchTile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(researchTile);
      await tester.pumpAndSettle();

      expect(find.byType(ResearchPublicationFormPage), findsOneWidget);

      // Submit empty form shows validation errors.
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Serial Number is required'), findsOneWidget);
      expect(repo.lastSubmission, isNull);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Serial Number'),
        'SR-101',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Research Title'),
        'Community Mediation Impact',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Book Name'),
        'Peace Channel Annual',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, "Enter Author's Name"),
        'Dr. Anto',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, "Enter Publisher's Name"),
        'Peace Channel',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Year'),
        '2025',
      );

      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(repo.lastSubmission, isNotNull);
      expect(repo.lastSubmission!.serialNumber, 'SR-101');
      expect(repo.lastSubmission!.researchTitle, 'Community Mediation Impact');
      expect(repo.lastSubmission!.bookName, 'Peace Channel Annual');
      expect(repo.lastSubmission!.authorName, 'Dr. Anto');
      expect(repo.lastSubmission!.publishedBy, 'Peace Channel');
      expect(repo.lastSubmission!.yearOfPublication, '2025');
    },
  );

  _registerSuccessStoryTests();
  _registerPeaceEducationTests();
  _registerDebugUnitCoverageTests();
}

class _FakeResearchRepository implements ResearchRepository {
  ResearchSubmission? lastSubmission;

  @override
  Future<String> createResearch(ResearchSubmission submission) async {
    lastSubmission = submission;
    return 'res-1';
  }
}

class _FakeSuccessStoryRepository implements SuccessStoryRepository {
  SuccessStorySubmission? lastSubmission;

  @override
  Future<String> createSuccessStory(SuccessStorySubmission submission) async {
    lastSubmission = submission;
    return 'story-1';
  }
}

void _registerSuccessStoryTests() {
  test('SuccessStorySubmission.toFirestore uses exact success_stories keys', () {
    const submission = SuccessStorySubmission(
      title: 'Peace Club Transformation',
      introduction: 'Intro text',
      background: 'Background context',
      intervention: 'Mediation workshop',
      transformation: 'Students resolved conflict',
      conclusion: 'Sustained peace club',
      createdBy: 'uid-77',
    );

    final map = submission.toFirestore(createdAt: 'ts');
    expect(map['title'], 'Peace Club Transformation');
    expect(map['introduction'], 'Intro text');
    expect(map['background'], 'Background context');
    expect(map['intervention'], 'Mediation workshop');
    expect(map['transformation'], 'Students resolved conflict');
    expect(map['conclusion'], 'Sustained peace club');
    expect(map['created_by'], 'uid-77');
    expect(map['created_at'], 'ts');
  });

  testWidgets(
    'CreateEventPage opens SuccessStoryFormPage and submits valid fields',
    (WidgetTester tester) async {
      final repo = _FakeSuccessStoryRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateEventPage(successStoryRepository: repo),
          ),
        ),
      );

      final storyTile = find.text('Success Story');
      await tester.scrollUntilVisible(
        storyTile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(storyTile);
      await tester.pumpAndSettle();

      expect(find.byType(SuccessStoryFormPage), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Title'),
        'School Peace Dialogue',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Introduction'),
        'Started in Dimapur.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Background'),
        'Two groups had tension.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Intervention'),
        'Peer mediation sessions.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Transformation'),
        'Both groups collaborated.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Conclusion'),
        'Ongoing weekly club.',
      );

      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(repo.lastSubmission, isNotNull);
      expect(repo.lastSubmission!.title, 'School Peace Dialogue');
      expect(repo.lastSubmission!.introduction, 'Started in Dimapur.');
      expect(repo.lastSubmission!.background, 'Two groups had tension.');
      expect(repo.lastSubmission!.intervention, 'Peer mediation sessions.');
      expect(repo.lastSubmission!.transformation, 'Both groups collaborated.');
      expect(repo.lastSubmission!.conclusion, 'Ongoing weekly club.');
    },
  );
}

class _FakePeaceEducationRepository implements PeaceEducationRepository {
  _FakePeaceEducationRepository({
    this.items = const <PeaceEducationModel>[],
    this.onFetch,
  });

  final List<PeaceEducationModel> items;
  final Future<List<PeaceEducationModel>> Function()? onFetch;

  @override
  Future<List<PeaceEducationModel>?> fetchCachedItems() async => null;

  @override
  Future<List<PeaceEducationModel>> fetchItems() async {
    if (onFetch != null) {
      return onFetch!();
    }
    return items;
  }
}

void _registerPeaceEducationTests() {
  test('PeaceEducationModel.fromFirestore handles arrays and null fields', () {
    final model = PeaceEducationModel.fromFirestore('pe-1', <String, dynamic>{
      'title': 'Peace Anthem',
      'description': 'Sample description',
      'images': <String>['https://example.com/1.jpg', ''],
      'links': <String>[
        'https://www.youtube.com/watch?v=1',
        'https://www.youtube.com/watch?v=2',
      ],
      'date': '7th March, 2025',
    });

    expect(model.title, 'Peace Anthem');
    expect(model.description, 'Sample description');
    expect(model.images, <String>['https://example.com/1.jpg']);
    expect(model.links.length, 2);
    expect(model.dateLabel, '7th March, 2025');

    final empty = PeaceEducationModel.fromFirestore('pe-2', <String, dynamic>{});
    expect(empty.displayTitle, 'Peace Education');
    expect(empty.images, isEmpty);
    expect(empty.links, isEmpty);
  });

  testWidgets(
    'CreateEventPage opens PeaceEducationPage, expands card, and shows YouTube buttons',
    (WidgetTester tester) async {
      final repo = _FakePeaceEducationRepository(
        items: const <PeaceEducationModel>[
          PeaceEducationModel(
            id: 'pe-1',
            title: 'Peace Anthem',
            description: 'Sample YouTube videos for testing.',
            images: <String>[],
            links: <String>[
              'https://www.youtube.com/watch?v=1',
              'https://www.youtube.com/watch?v=2',
              'https://www.youtube.com/watch?v=3',
            ],
            dateLabel: '7th March, 2025',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateEventPage(peaceEducationRepository: repo),
          ),
        ),
      );

      final peaceEdTile = find.text('Peace Education');
      await tester.scrollUntilVisible(
        peaceEdTile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(peaceEdTile);
      await tester.pumpAndSettle();

      expect(find.byType(PeaceEducationPage), findsOneWidget);
      expect(find.text('Peace Anthem'), findsOneWidget);
      expect(find.text('7th March, 2025'), findsOneWidget);
      expect(find.text('Sample YouTube videos for testing.'), findsNothing);

      // Expand card to reveal description and 3 YouTube buttons.
      await tester.tap(find.byIcon(Icons.keyboard_double_arrow_down));
      await tester.pumpAndSettle();

      expect(find.text('Sample YouTube videos for testing.'), findsOneWidget);
      expect(find.text('YouTube'), findsNWidgets(3));
    },
  );
}

class _FakeEventRepository implements EventRepository {
  EventSubmission? lastSubmission;
  Uint8List? lastImageBytes;
  String? lastImageExtension;

  @override
  Future<String> createEvent(
    EventSubmission submission, {
    Uint8List? imageBytes,
    String imageExtension = 'jpg',
  }) async {
    lastSubmission = submission;
    lastImageBytes = imageBytes;
    lastImageExtension = imageExtension;
    return 'event-123';
  }
}

void _registerDebugUnitCoverageTests() {
  testWidgets(
    'PeaceBottomNav renders 4 tabs for member and 5 tabs for coordinator',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: PeaceBottomNav(
              currentIndex: 0,
              onTap: (_) {},
              isCoordinator: false,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('UN SDG'), findsOneWidget);
      expect(find.bySemanticsLabel('Create'), findsNothing);
      expect(find.bySemanticsLabel('Volunteer'), findsOneWidget);
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: PeaceBottomNav(
              currentIndex: 0,
              onTap: (_) {},
              isCoordinator: true,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('UN SDG'), findsOneWidget);
      expect(find.bySemanticsLabel('Create'), findsOneWidget);
      expect(find.bySemanticsLabel('Volunteer'), findsOneWidget);
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    },
  );

  testWidgets(
    'PeaceAppBar and PeaceBottomNav remain visible across CircularsPage, CreateEventFormPage, and EditProfilePage',
    (WidgetTester tester) async {
      final repo = _FakeHomeRepository(
        onFetch: () async => <EventModel>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            homeTab: HomePage(repository: repo),
            isCoordinator: true,
            partnersRepository: _FakePartnersRepository(
              onFetch: () async => PartnerModel.samplePartners,
            ),
            helpdeskRepository: _FakeHelpdeskRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      // CircularsPage keeps PeaceAppBar and PeaceBottomNav visible.
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(CircularsPage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      await WidgetsBinding.instance.handlePopRoute();
      await tester.pumpAndSettle();

      // CreateEventFormPage keeps PeaceAppBar and PeaceBottomNav visible.
      await tester.tap(find.bySemanticsLabel('Create'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peace Club'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateEventFormPage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);

      // EditProfilePage keeps PeaceAppBar and PeaceBottomNav visible.
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.byType(PeaceAppBar), findsOneWidget);
      expect(find.byType(PeaceBottomNav), findsOneWidget);
    },
  );

  testWidgets(
    'PeaceEducationPage handles EmptyView and ErrorView with Retry recovery',
    (WidgetTester tester) async {
      final emptyRepo = _FakePeaceEducationRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PeaceEducationPage(repository: emptyRepo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('No Peace Education Content'), findsOneWidget);

      var attempts = 0;
      final retryRepo = _FakePeaceEducationRepository(
        onFetch: () async {
          attempts += 1;
          if (attempts == 1) {
            throw Exception('Network error');
          }
          return const <PeaceEducationModel>[
            PeaceEducationModel(
              id: 'pe-retry',
              title: 'Recovered Peace Module',
              description: 'Loaded after retry.',
              images: <String>[],
              links: <String>[],
              dateLabel: '10th April, 2025',
            ),
          ];
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PeaceEducationPage(
              key: const ValueKey<String>('retry-pe'),
              repository: retryRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Recovered Peace Module'), findsOneWidget);
    },
  );

  testWidgets(
    'HomePage incremental batching renders first 5 events, loads more on scroll, and clearing search restores all events',
    (WidgetTester tester) async {
      final events = List<EventModel>.generate(
        15,
        (index) {
          final number = (index + 1).toString().padLeft(2, '0');
          return _sampleEvent(
            id: 'batch-$number',
            eventName: 'Batch Event $number',
            eventType: 'Peace Club',
          );
        },
      );

      final repo = _FakeHomeRepository(onFetch: () async => events);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomePage(repository: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // First batch (_batchSize = 5) shows initial events without rendering item 06+.
      expect(find.textContaining('Batch Event 01'), findsOneWidget);
      expect(find.textContaining('Batch Event 06'), findsNothing);

      // Scroll through the feed to trigger incremental batching up to item 06 and 15.
      await tester.scrollUntilVisible(
        find.textContaining('Batch Event 06'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Batch Event 06 (club)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining('Batch Event 15'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Batch Event 15 (club)'), findsOneWidget);

      // Search filters to a single event, and clearing restores the feed.
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Batch Event 15');
      await tester.pumpAndSettle();

      expect(find.text('Batch Event 15 (club)'), findsOneWidget);
      expect(find.textContaining('Batch Event 01'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(TextField),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Batch Event 01'), findsOneWidget);
    },
  );

  test(
    'HomeController.loadMoreEvents appends page 2 from PaginatedHomeRepository and stops when hasMore is false',
    () async {
      final page1 = List<EventModel>.generate(
        10,
        (index) {
          final number = (index + 1).toString().padLeft(2, '0');
          return _sampleEvent(
            id: 'page1-$number',
            eventName: 'Page 1 Event $number',
            eventType: 'Peace Club',
          );
        },
      );
      final page2 = List<EventModel>.generate(
        3,
        (index) {
          final number = (index + 1).toString().padLeft(2, '0');
          return _sampleEvent(
            id: 'page2-$number',
            eventName: 'Page 2 Event $number',
            eventType: 'Peace Club',
          );
        },
      );

      final cursorsRequested = <Object?>[];
      final repo = _FakePaginatedHomeRepository(
        onFetchPage: ({int limit = 10, Object? startAfter}) async {
          cursorsRequested.add(startAfter);
          if (startAfter == null) {
            return EventsPage(
              items: page1,
              lastCursor: 'cursor-1',
              hasMore: true,
            );
          }
          if (startAfter == 'cursor-1') {
            return EventsPage(
              items: page2,
              lastCursor: 'cursor-2',
              hasMore: false,
            );
          }
          return const EventsPage(items: <EventModel>[], hasMore: false);
        },
      );

      final controller = HomeController(repository: repo);
      await controller.loadEvents();

      expect(controller.status, HomeStatus.success);
      expect(controller.events.length, 10);
      expect(controller.hasMore, isTrue);
      expect(controller.isLoadingMore, isFalse);
      expect(cursorsRequested, <Object?>[null]);

      await controller.loadMoreEvents();

      expect(controller.events.length, 13);
      expect(controller.events.last.id, 'page2-03');
      expect(controller.hasMore, isFalse);
      expect(controller.isLoadingMore, isFalse);
      expect(cursorsRequested, <Object?>[null, 'cursor-1']);

      // Subsequent loadMoreEvents call must be a no-op once hasMore is false.
      await controller.loadMoreEvents();

      expect(controller.events.length, 13);
      expect(cursorsRequested, <Object?>[null, 'cursor-1']);
    },
  );

  test(
    'AuthController cold-cache fallback has isCoordinatorFlag == false',
    () async {
      final authRepo = _FakeAuthRepository();
      final serverCompleter = Completer<UserProfile>();
      final controller = AuthController(
        repository: _ColdCacheAuthRepo(authRepo, serverCompleter.future),
      );
      addTearDown(controller.dispose);

      // Let authUidChanges() emit its initial null and attach to the stream.
      await Future<void>.delayed(const Duration(milliseconds: 10));
      authRepo.emitUid('cold-uid-1');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(controller.status, AuthStatus.authenticated);
      expect(controller.profile, isNotNull);
      expect(controller.profile!.isCoordinatorFlag, isFalse);
      expect(controller.profile!.isCoordinator, isFalse);

      // Complete pending server fetch cleanly.
      serverCompleter.complete(controller.profile!);
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'VersionService exposes currentVersionCode == 5 and expectedAndroidPackage == peace.channel.nagaland',
    () {
      expect(VersionService.currentVersionCode, 5);
      expect(VersionService.expectedAndroidPackage, 'peace.channel.nagaland');
    },
  );

  testWidgets(
    'OurPartnersPage Partner Schools button opens directory sheet without coming soon text',
    (WidgetTester tester) async {
      final repo = _FakePartnersRepository(
        onFetch: () async => PartnerModel.samplePartners,
        onFetchSchools: () async => const [
          PartnerSchool(
            id: 'school-1',
            name: 'Test Peace School',
            location: 'Dimapur, Nagaland',
            category: 'School',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: OurPartnersPage(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('List of our partner schools'));
      await tester.pumpAndSettle();

      expect(find.text('Partner Schools'), findsOneWidget);
      expect(find.text('Test Peace School'), findsOneWidget);
      expect(find.textContaining('coming soon'), findsNothing);
      expect(
        find.textContaining('Full school directory sync is coming soon.'),
        findsNothing,
      );
    },
  );
}

class _ColdCacheAuthRepo implements AuthRepository {
  _ColdCacheAuthRepo(this._inner, this._serverFuture);

  final _FakeAuthRepository _inner;
  final Future<UserProfile> _serverFuture;

  @override
  Stream<String?> authUidChanges() => _inner.authUidChanges();

  @override
  String? get currentUid => _inner.currentUid;

  @override
  Future<UserProfile?> fetchCachedProfile(String uid) async => null;

  @override
  Future<UserProfile> fetchProfile(String uid) => _serverFuture;

  @override
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String gender,
    String? avatarPath,
  }) =>
      _inner.register(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        gender: gender,
        avatarPath: avatarPath,
      );

  @override
  Future<void> sendPasswordReset(String email) => _inner.sendPasswordReset(email);

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) =>
      _inner.signIn(email: email, password: password);

  @override
  Future<void> signOut() => _inner.signOut();

  @override
  Future<UserProfile> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
    required String gender,
  }) =>
      _inner.updateProfile(
        uid: uid,
        fullName: fullName,
        phone: phone,
        gender: gender,
      );
}
