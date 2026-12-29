/// Items loaded page by page. A failed page is retried rather than skipped, and
/// a slow response from before a refresh is ignored.
class PagedList<T> {
  final Future<Map<String, dynamic>> Function(int page) fetch;
  final List<T> Function(Map<String, dynamic> data) parse;
  final void Function() onChange;

  PagedList({required this.fetch, required this.parse, required this.onChange});

  List<T> items = [];
  bool loading = false;
  bool loaded = false;
  int _page = 0;
  int _totalPages = 1;
  int _request = 0;

  bool get hasMore => loaded && _page < _totalPages;

  Future<void> refresh() => _load(1);

  Future<void> loadMore() async {
    if (loading || !hasMore) return;
    await _load(_page + 1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    loading = true;
    onChange();
    try {
      final data = await fetch(page);
      if (request != _request) return;
      final next = parse(data);
      items = page == 1 ? next : [...items, ...next];
      _page = page;
      _totalPages = data['total_pages'] ?? 1;
      loaded = true;
    } catch (_) {
      // error shown by ApiService
    } finally {
      if (request == _request) {
        loading = false;
        onChange();
      }
    }
  }
}
