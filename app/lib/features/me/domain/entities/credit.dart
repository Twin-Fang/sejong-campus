/// 크레딧을 받거나 쓴 한 건. [amount]는 쓰면 음수고 [balance]는 그 뒤에 남은 크레딧이다.
typedef CreditEntry = ({String id, String label, int amount, int balance, String? reason, DateTime createdAt});

/// 남은 크레딧과 내역 한 쪽. 최근 것부터다.
typedef Credit = ({int balance, int paid, int earned, List<CreditEntry> entries, int totalPages});
