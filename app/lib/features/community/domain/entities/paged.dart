/// 한 쪽에 받는 수. 서버의 기본값과 같다.
const pageSize = 20;

/// 이어 받는 목록에서 지금까지 받은 것.
class Paged<T> {
  const Paged({required this.items, required this.total, this.pages = 1});

  final List<T> items;
  final int total;

  /// 받은 쪽의 수.
  final int pages;

  bool get hasMore => pages * pageSize < total;
}
