import 'package:flutter/material.dart';
import '../core/base/base_view_model.dart';
import '../core/utils/paged_list.dart';
import '../models/coach_profile_model.dart';
import '../models/coaching_session_model.dart';

class HomeViewModel extends BaseViewModel {
  CoachProfileModel? profile;

  // Tab: 0 = Group Coaching, 1 = Private Booking
  int _selectedTab = 0;
  int get selectedTab => _selectedTab;
  void setTab(int tab, BuildContext context) {
    _selectedTab = tab;
    notifyListeners();
    if (tab == 0 && !groupSessions.loaded && !groupSessions.loading) loadSessions(context);
    if (tab == 1 && !privateBookings.loaded && !privateBookings.loading) privateBookings.refresh();
  }

  // Both lists ask the server for upcoming items only, so past ones cannot fill the first page.
  late final PagedList<CoachingSessionModel> groupSessions = PagedList(
    fetch: (page) => apiService.getSessions(null, page: page, period: 'upcoming'),
    parse: CoachingSessionModel.listFrom,
    onChange: notifyListeners,
  );

  late final PagedList<Map<String, dynamic>> privateBookings = PagedList(
    fetch: (page) => apiService.getPrivateBookings(null, page: page, period: 'upcoming'),
    parse: (data) => List<Map<String, dynamic>>.from(data['private_bookings'] ?? data['bookings'] ?? []),
    onChange: notifyListeners,
  );

  List<CoachingSessionModel> get todaySessions =>
      groupSessions.items.where((s) => s.isToday).toList();

  List<CoachingSessionModel> get upcomingSessions =>
      groupSessions.items.where((s) => !s.isToday && !s.isPast).toList();

  Future<void> loadSessions(BuildContext context) async {
    final sessions = groupSessions.refresh();
    // Load profile name for header
    if (profile == null) {
      try {
        profile = CoachProfileModel.fromJson(await apiService.getMe(context));
        notifyListeners();
      } catch (_) { /* non-critical */ }
    }
    await sessions;
  }

  Future<void> refresh(BuildContext context) =>
      _selectedTab == 0 ? loadSessions(context) : privateBookings.refresh();
}
