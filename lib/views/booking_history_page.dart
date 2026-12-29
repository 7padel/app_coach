import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/services/api_service.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/paged_list.dart';
import '../models/coaching_session_model.dart';
import '../widgets/booking_history_tile.dart';
import '../widgets/load_more_button.dart';
import 'coach_booking_detail_page.dart';
import 'session_detail_page.dart';

class BookingHistoryPage extends StatefulWidget {
  const BookingHistoryPage({super.key});

  @override
  State<BookingHistoryPage> createState() => _BookingHistoryPageState();
}

class _BookingHistoryPageState extends State<BookingHistoryPage> {
  int _selectedTab = 0; // 0 = Upcoming, 1 = Past

  // One pair of lists per tab, so each tab pages through its own history.
  late final _sessions = [_sessionList('upcoming'), _sessionList('past')];
  late final _privateBookings = [_privateList('upcoming'), _privateList('past')];

  PagedList<CoachingSessionModel> _sessionList(String period) => PagedList(
        fetch: (page) => ApiService().getSessions(null, page: page, period: period),
        parse: CoachingSessionModel.listFrom,
        onChange: _changed,
      );

  PagedList<Map<String, dynamic>> _privateList(String period) => PagedList(
        fetch: (page) => ApiService().getPrivateBookings(null, page: page, period: period),
        parse: (data) => List<Map<String, dynamic>>.from(data['private_bookings'] ?? data['bookings'] ?? []),
        onChange: _changed,
      );

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    // After the first frame, because loading marks the page dirty straight away.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() =>
      Future.wait([_sessions[_selectedTab].refresh(), _privateBookings[_selectedTab].refresh()]);

  void _selectTab(int tab) {
    setState(() => _selectedTab = tab);
    if (!_sessions[tab].loaded && !_sessions[tab].loading) _sessions[tab].refresh();
    if (!_privateBookings[tab].loaded && !_privateBookings[tab].loading) _privateBookings[tab].refresh();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return const Color(0xFF22C55E);
      case 'completed': return const Color(0xFF3B82F6);
      case 'cancelled': return const Color(0xFFEF4444);
      default: return AppColors.primary;
    }
  }

  // Split items into upcoming/past
  List<Map<String, dynamic>> _filterPrivate(bool upcoming) {
    final now = DateTime.now();
    final filtered = _privateBookings[_selectedTab].items.where((b) {
      final dateStr = b['session_date'] ?? b['booking_date'] ?? '';
      final endTimeStr = (b['end_time'] ?? '23:59').toString();
      final d = DateTime.tryParse(dateStr);
      if (d == null) return false;
      final endParts = endTimeStr.split(':');
      final endHour = int.tryParse(endParts.isNotEmpty ? endParts[0] : '23') ?? 23;
      final endMin = int.tryParse(endParts.length > 1 ? endParts[1] : '59') ?? 59;
      final endDateTime = DateTime(d.year, d.month, d.day, endHour, endMin);
      return upcoming ? endDateTime.isAfter(now) : !endDateTime.isAfter(now);
    }).toList();
    // Sort: nearest first for upcoming, most recent first for past
    filtered.sort((a, b) {
      final da = DateTime.tryParse(a['session_date'] ?? a['booking_date'] ?? '') ?? DateTime(2000);
      final db = DateTime.tryParse(b['session_date'] ?? b['booking_date'] ?? '') ?? DateTime(2000);
      return upcoming ? da.compareTo(db) : db.compareTo(da);
    });
    return filtered;
  }

  List<CoachingSessionModel> _filterSessions(bool upcoming) {
    final filtered = _sessions[_selectedTab].items.where((s) => upcoming ? !s.isPast : s.isPast).toList();
    filtered.sort((a, b) {
      final da = DateTime.tryParse(a.sessionDate) ?? DateTime(2000);
      final db = DateTime.tryParse(b.sessionDate) ?? DateTime(2000);
      return upcoming ? da.compareTo(db) : db.compareTo(da);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF1D3916),
            child: SafeArea(
              bottom: false,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                    const Expanded(child: Center(child: Text('Booking History', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)))),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Upcoming / Past tab switcher
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(color: const Color(0xFFDCEAC8), borderRadius: BorderRadius.circular(40)),
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                _TabBtn(label: 'Upcoming', selected: _selectedTab == 0, onTap: () => _selectTab(0)),
                _TabBtn(label: 'Past', selected: _selectedTab == 1, onTap: () => _selectTab(1)),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: RefreshIndicator(onRefresh: _refresh, child: _buildList()),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final isUpcoming = _selectedTab == 0;
    final privateBks = _filterPrivate(isUpcoming);
    final groupSessions = _filterSessions(isUpcoming);
    final sessionPages = _sessions[_selectedTab];
    final privatePages = _privateBookings[_selectedTab];
    final isEmpty = privateBks.isEmpty && groupSessions.isEmpty;

    if (isEmpty && (sessionPages.loading || privatePages.loading)) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (isEmpty) ...[
          const SizedBox(height: 64),
          Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          Text(isUpcoming ? 'No Upcoming Bookings' : 'No Past Bookings', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Your booking history will appear here.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
        ],

        // Private bookings section
        if (privateBks.isNotEmpty || privatePages.hasMore) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Private Booking', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1D3916))),
          ),
          ...privateBks.map((b) => _buildPrivateCard(b)),
          if (privatePages.hasMore) LoadMoreButton(loading: privatePages.loading, onTap: privatePages.loadMore),
          const SizedBox(height: 16),
        ],

        // Group coaching section
        if (groupSessions.isNotEmpty || sessionPages.hasMore) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Group Coaching', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1D3916))),
          ),
          ...groupSessions.map((s) => _buildSessionCard(s)),
          if (sessionPages.hasMore) LoadMoreButton(loading: sessionPages.loading, onTap: sessionPages.loadMore),
        ],
      ],
    );
  }

  Widget _buildPrivateCard(Map<String, dynamic> booking) {
    final status = booking['status'] ?? 'Pending';
    final arenaName = booking['arena']?['name'] ?? booking['arena_name'] ?? '';
    final arenaAddress = booking['display_address'] ?? booking['arena']?['address'] ?? '';
    final date = booking['session_date'] ?? booking['booking_date'] ?? '';
    final startTime = (booking['start_time'] ?? '').toString();
    final endTime = (booking['end_time'] ?? '').toString();
    final displayId = booking['display_id']?.toString() ?? booking['id']?.toString().substring(0, 8) ?? '';
    final players = booking['players'] as List<dynamic>? ?? [];
    final playerImgs = players.map((p) => (p['document_url'] ?? p['Document']?['document_url'] ?? '') as String).toList();

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CoachBookingDetailPage(
        playerName: players.isNotEmpty ? (players.first['name'] ?? 'Player') : 'Player',
        playerPhone: players.isNotEmpty ? (players.first['phone'] ?? '') : '',
        date: date,
        timeRange: '${startTime.length >= 5 ? startTime.substring(0, 5) : startTime} - ${endTime.length >= 5 ? endTime.substring(0, 5) : endTime}',
        arenaName: arenaName,
        arenaAddress: arenaAddress,
        status: status,
        price: booking['price']?.toString() ?? '0',
        playerImages: playerImgs,
        privateBookingId: booking['id']?.toString(),
      ))),
      child: BookingHistoryTile(
        bookingId: displayId,
        matchType: 'Private Match',
        venue: arenaName,
        address: arenaAddress,
        dateTime: '${DateHelper.prettyDate(date)} ${DateHelper.prettyTimeRange(startTime, endTime)}',
        statusLabel: status.isNotEmpty ? status[0].toUpperCase() + status.substring(1) : status,
        statusColor: _statusColor(status),
        statusTextColor: Colors.white,
        playerImages: playerImgs,
        isPastOrder: _selectedTab == 1,
      ),
    );
  }

  Widget _buildSessionCard(CoachingSessionModel session) {
    final status = session.status;
    final statusLabel = status.isNotEmpty ? status[0].toUpperCase() + status.substring(1) : status;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SessionDetailPage(session: session))),
      child: BookingHistoryTile(
        bookingId: '',
        matchType: 'Group Coaching',
        venue: session.arenaName ?? session.coaching?.title ?? 'Session',
        address: session.displayAddress ?? '',
        dateTime: '${DateHelper.prettyDate(session.sessionDate)} ${DateHelper.prettyTimeRange(session.startTime, session.endTime)}',
        statusLabel: statusLabel,
        statusColor: _statusColor(status),
        statusTextColor: Colors.white,
        playerImages: session.registeredPlayers.map((p) => p.documentUrl ?? '').toList(),
        isPastOrder: _selectedTab == 1,
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: selected ? const Color(0xFF1D3916) : Colors.transparent, borderRadius: BorderRadius.circular(40)),
          child: Center(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: selected ? Colors.white : Colors.black))),
        ),
      ),
    );
  }
}
