import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padel_coach/core/services/api_service.dart';
import 'package:padel_coach/core/utils/paged_list.dart';
import 'package:padel_coach/models/coaching_session_model.dart';
import 'package:padel_coach/viewmodels/home_view_model.dart';
import 'package:padel_coach/views/session_detail_page.dart';

class FakeApi extends ApiService {
  final calls = <String>[];

  @override
  Future<Map<String, dynamic>> getMe(BuildContext? context) async => throw Exception('offline');

  @override
  Future<Map<String, dynamic>> getSessions(BuildContext? context,
      {String? date, String? status, String? period, int page = 1}) async {
    calls.add('group $period $page');
    return {
      'sessions': [
        {'id': 's$page', 'session_date': '2999-01-0$page', 'end_time': '10:00:00'}
      ],
      'total_pages': 2,
    };
  }

  @override
  Future<Map<String, dynamic>> getPrivateBookings(BuildContext? context,
      {String? status, String? period, int page = 1}) async {
    calls.add('private $period $page');
    return {
      'private_bookings': [
        {'id': 'p$page'}
      ],
      'total_pages': 2,
    };
  }
}

class TestModel extends HomeViewModel {
  final FakeApi fake = FakeApi();
  @override
  ApiService get apiService => fake;
}

void main() {
  testWidgets('home asks for upcoming items and pages both tabs', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final model = TestModel();
    await model.loadSessions(context);
    await model.groupSessions.loadMore();
    await model.groupSessions.loadMore();
    expect(model.upcomingSessions.map((s) => s.id), ['s1', 's2']);
    expect(model.groupSessions.hasMore, false);

    model.setTab(1, context);
    await tester.pump();
    await model.privateBookings.loadMore();
    expect(model.privateBookings.items.map((b) => b['id']), ['p1', 'p2']);
    expect(model.fake.calls,
        ['group upcoming 1', 'group upcoming 2', 'private upcoming 1', 'private upcoming 2']);
  });

  test('a failed page is retried, not skipped', () async {
    final asked = <int>[];
    var fail = false;
    final list = PagedList<int>(
      fetch: (page) async {
        asked.add(page);
        if (fail) throw Exception('offline');
        return {'total_pages': 3, 'page': page};
      },
      parse: (data) => [data['page'] as int],
      onChange: () {},
    );
    await list.refresh();
    fail = true;
    await list.loadMore();
    expect(list.items, [1]);
    expect(list.hasMore, true);
    fail = false;
    await list.loadMore();
    expect(asked, [1, 2, 2]);
    expect(list.items, [1, 2]);
  });

  testWidgets('group session shows names and per-player price, never phones', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = CoachingSessionModel.fromJson({
      'session_date': '2026-12-30',
      'start_time': '09:00:00',
      'end_time': '10:00:00',
      'arena_name': 'Arena A',
      'display_address': 'Arena A with a rather long name, Pune, Maharashtra',
      'coaching': {
        'title': 'Beginner programme with a long descriptive title',
        'price_per_person': '1250.00',
        'max_players': 8,
      },
      'registered_players': [
        {'player_id': '1', 'name': 'Asha', 'phone': '5550001111'},
        {'player_id': '2', 'name': 'Ravi', 'phone': '5550002222'},
      ],
    });
    await tester.pumpWidget(MaterialApp(home: SessionDetailPage(session: session)));
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text('Price per player'), findsOneWidget);
    expect(find.text('₹1250'), findsOneWidget);
    expect(find.textContaining('555000'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
