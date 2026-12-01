import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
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
}
