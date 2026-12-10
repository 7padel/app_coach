import 'package:flutter_test/flutter_test.dart';
import 'package:padel_coach/models/coaching_session_model.dart';

void main() {
  test('all assigned coaches and courts survive response parsing', () {
    final session = CoachingSessionModel.fromJson({
      'assigned_coaches': [
        {'full_name': 'Anu', 'is_lead': true},
        {'full_name': 'Sam'},
      ],
      'assigned_courts': [
        {'court_name': 'Court 1'},
        {'court_name': 'Court 2'},
      ],
    });
    expect(session.coachNames, ['Anu (lead)', 'Sam']);
    expect(session.courtNames, ['Court 1', 'Court 2']);
    expect(session.startTime, '');
    expect(CoachingSessionModel.fromJson({}).coachNames, isEmpty);
  });
}
