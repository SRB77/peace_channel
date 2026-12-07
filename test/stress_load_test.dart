import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/features/events/controllers/create_event_controller.dart';
import 'package:peace_channel/features/events/controllers/research_controller.dart';
import 'package:peace_channel/features/events/controllers/success_story_controller.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/models/event_submission.dart';
import 'package:peace_channel/features/events/models/peace_education_model.dart';
import 'package:peace_channel/features/events/models/research_submission.dart';
import 'package:peace_channel/features/events/models/success_story_submission.dart';
import 'package:peace_channel/features/events/services/event_repository.dart';
import 'package:peace_channel/features/events/services/research_repository.dart';
import 'package:peace_channel/features/events/services/success_story_repository.dart';
import 'package:peace_channel/features/home/controllers/home_controller.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/shared/widgets/app_shell.dart';

class _SlowHomeRepository implements HomeRepository {
  _SlowHomeRepository({
    required this.serverCompleter,
  });

  final Completer<List<EventModel>> serverCompleter;

  @override
  Future<List<EventModel>?> fetchCachedEvents() =>
      Future<List<EventModel>?>.value(null);

  @override
  Future<List<EventModel>> fetchEvents() => serverCompleter.future;
}

class _StampedePaginatedRepo implements PaginatedHomeRepository {
  int fetchPageCalls = 0;

  @override
  Future<List<EventModel>?> fetchCachedEvents() async => null;

  @override
  Future<List<EventModel>> fetchEvents() async => const <EventModel>[];

  @override
  Future<EventsPage> fetchEventsPage({
    int limit = 10,
    Object? startAfter,
  }) async {
    fetchPageCalls += 1;
    await Future<void>.delayed(const Duration(milliseconds: 25));
    return EventsPage(
      items: List<EventModel>.generate(
        limit,
        (i) => EventModel.fromFirestore('p-$fetchPageCalls-$i', <String, dynamic>{
          'eventName': 'Page $fetchPageCalls Event $i',
          'eventType': 'Peace Club',
        }),
      ),
      lastCursor: 'cursor-$fetchPageCalls',
      hasMore: fetchPageCalls < 3,
    );
  }
}

class _SlowEventRepository implements EventRepository {
  _SlowEventRepository(this.completer);
  final Completer<String> completer;

  @override
  Future<String> createEvent(
    EventSubmission submission, {
    dynamic imageBytes,
    String imageExtension = 'jpg',
  }) =>
      completer.future;
}

class _SlowResearchRepository implements ResearchRepository {
  _SlowResearchRepository(this.completer);
  final Completer<String> completer;

  @override
  Future<String> createResearch(ResearchSubmission submission) =>
      completer.future;
}

class _SlowSuccessStoryRepository implements SuccessStoryRepository {
  _SlowSuccessStoryRepository(this.completer);
  final Completer<String> completer;

  @override
  Future<String> createSuccessStory(SuccessStorySubmission submission) =>
      completer.future;
}

void main() {
  test(
    'STRESS 1: HomeController.loadEvents() after dispose() must not throw',
    () async {
      final serverCompleter = Completer<List<EventModel>>();
      final controller = HomeController(
        repository: _SlowHomeRepository(serverCompleter: serverCompleter),
      );

      final future = controller.loadEvents();
      controller.dispose();

      serverCompleter.complete(<EventModel>[
        EventModel.fromFirestore('e-1', <String, dynamic>{'eventName': 'Late'}),
      ]);
      await future;
    },
  );

  test(
    'STRESS 2: CreateEventController.submit() after dispose() must not throw',
    () async {
      final completer = Completer<String>();
      final controller = CreateEventController(
        repository: _SlowEventRepository(completer),
      );

      final future = controller.submit(
        EventSubmission(
          eventType: 'Workshop',
          type: 'Peace Club',
          eventName: 'Late Submit',
          description: 'Desc',
          startingDate: DateTime(2026, 5, 1),
          endingDate: DateTime(2026, 5, 2),
          stateName: 'Nagaland',
          district: 'Dimapur',
          place: 'Hall',
          male: 5,
          female: 5,
        ),
      );
      controller.dispose();
      completer.complete('doc-late');
      await future;
    },
  );

  test(
    'STRESS 3: Concurrent loadMoreEvents() stampede triggers only 1 page fetch per page',
    () async {
      final repo = _StampedePaginatedRepo();
      final controller = HomeController(repository: repo);
      await controller.loadEvents();
      expect(repo.fetchPageCalls, 1);

      await Future.wait(
        List<Future<void>>.generate(10, (_) => controller.loadMoreEvents()),
      );
      expect(repo.fetchPageCalls, 2);
      expect(controller.events.length, 20);
      controller.dispose();
    },
  );

  test(
    'STRESS 4: Fuzz malformed & hostile Firestore payloads for EventModel & PeaceEducationModel',
    () {
      final hostileInputs = <Map<String, dynamic>>[
        <String, dynamic>{},
        <String, dynamic>{
          'eventName': 12345,
          'male': -99,
          'female': 'not-a-number',
          'startingDate': 'invalid-date',
          'endingDate': 999999999999999999,
          'photo': <dynamic>[null, 42, '   '],
          'description': 'A' * 10000,
        },
        <String, dynamic>{
          'eventName': null,
          'eventType': null,
          'type': null,
          'male': 999999,
          'female': 1,
        },
      ];

      for (var i = 0; i < hostileInputs.length; i++) {
        final e = EventModel.fromFirestore('fuzz-$i', hostileInputs[i]);
        expect(e.male >= 0, isTrue);
        expect(e.female >= 0, isTrue);
        expect(e.displayTitle.isNotEmpty, isTrue);
      }

      final pe = PeaceEducationModel.fromFirestore('pe-fuzz', <String, dynamic>{
        'title': null,
        'images': 'not-a-list',
        'links': <dynamic>[null, 123, ''],
      });
      expect(pe.displayTitle, 'Peace Education');
      expect(pe.images, isEmpty);
      expect(pe.links, <String>['123']);
    },
  );

  testWidgets(
    'STRESS 5: HomePage 1,000-event load, rapid scrolling, and 30 rapid searches',
    (WidgetTester tester) async {
      final events = List<EventModel>.generate(
        1000,
        (i) => EventModel.fromFirestore('stress-$i', <String, dynamic>{
          'eventName': 'Stress Event $i',
          'eventType': EventCategory.all[i % EventCategory.all.length].title,
          'district': i.isEven ? 'Dimapur' : 'Kohima',
          'stateName': 'Nagaland',
          'male': i,
          'female': i + 1,
        }),
      );

      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomePage(
              repository: _SlowHomeRepository(
                serverCompleter: Completer<List<EventModel>>()..complete(events),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final initialLoadMs = sw.elapsedMilliseconds;

      // Rapid scroll stress (20 fast flings).
      sw.reset();
      for (var i = 0; i < 20; i++) {
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, -600),
          1800,
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      final scrollMs = sw.elapsedMilliseconds;

      // Rapid search stress (25 queries).
      sw.reset();
      await tester.tap(find.byIcon(Icons.search));
      await tester.pump();
      for (var i = 0; i < 25; i++) {
        await tester.enterText(find.byType(TextField), 'Stress Event ${i * 37}');
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      final searchMs = sw.elapsedMilliseconds;

      // Print measured timings for the stress report.
      // ignore: avoid_print
      print(
        'STRESS_TIMINGS initialLoadMs=$initialLoadMs scroll20Ms=$scrollMs search25Ms=$searchMs',
      );
      expect(find.byType(HomePage), findsOneWidget);
    },
  );

  testWidgets(
    'STRESS 6: AppShell rapid 20x tab switching + nested push/pop back stress',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AppShell(
            homeTab: Center(child: Text('Stress Home')),
            isCoordinator: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final labels = <String>['UN SDG', 'Create', 'Volunteer', 'Profile', 'Home'];
      for (var round = 0; round < 4; round++) {
        for (final label in labels) {
          await tester.tap(find.bySemanticsLabel(label));
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      await tester.pumpAndSettle();

      // Open Circulars via bell, pop via back, open About, pop via back.
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Stress Home'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Peace Channel'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Stress Home'), findsOneWidget);
    },
  );

  test(
    'STRESS 7: ResearchController.submit() after dispose() must not throw',
    () async {
      final completer = Completer<String>();
      final controller = ResearchController(
        repository: _SlowResearchRepository(completer),
      );

      final future = controller.submit(
        const ResearchSubmission(
          serialNumber: 'RS-01',
          researchTitle: 'Late Research',
          bookName: 'Peace Journal',
          authorName: 'Author',
          publishedBy: 'Publisher',
          yearOfPublication: '2026',
        ),
      );
      controller.dispose();
      completer.complete('research-late');
      expect(await future, isFalse);
    },
  );

  test(
    'STRESS 8: SuccessStoryController.submit() after dispose() must not throw',
    () async {
      final completer = Completer<String>();
      final controller = SuccessStoryController(
        repository: _SlowSuccessStoryRepository(completer),
      );

      final future = controller.submit(
        const SuccessStorySubmission(
          title: 'Late Story',
          introduction: 'Intro',
          background: 'Bg',
          intervention: 'Intervention',
          transformation: 'Transformation',
          conclusion: 'Conclusion',
        ),
      );
      controller.dispose();
      completer.complete('story-late');
      expect(await future, isFalse);
    },
  );
}
