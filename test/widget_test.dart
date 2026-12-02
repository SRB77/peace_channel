import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/features/about/views/about_page.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/views/create_event_page.dart';
import 'package:peace_channel/features/helpdesk/views/helpdesk_page.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/features/internships/models/internship_application.dart';
import 'package:peace_channel/features/internships/services/internship_repository.dart';
import 'package:peace_channel/features/internships/views/volunteer_page.dart';
import 'package:peace_channel/features/partners/views/our_partners_page.dart';
import 'package:peace_channel/features/profile/views/edit_profile_page.dart';
import 'package:peace_channel/features/profile/views/profile_page.dart';
import 'package:peace_channel/features/sdg/views/un_sdg_page.dart';
import 'package:peace_channel/main.dart';
import 'package:peace_channel/shared/widgets/peace_app_bar.dart';
import 'package:peace_channel/shared/widgets/peace_bottom_nav.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({required this.onFetch});

  Future<List<EventModel>> Function() onFetch;

  @override
  Future<List<EventModel>> fetchEvents() => onFetch();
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
        PeaceChannelApp(
          homeTab: HomePage(repository: repo),
          isCoordinator: true,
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
        PeaceChannelApp(
          homeTab: HomePage(repository: repo),
          isCoordinator: true,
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

      // Empty submit triggers validation errors.
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(find.text('Please enter a valid phone number'), findsOneWidget);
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
}
