/// 처음 온 학생의 로그인 응답. 가입 표는 메모리에만 둔다.
class SignupDraft {
  const SignupDraft({required this.ticket, required this.items});

  final String ticket;

  /// 동의를 받아야 하는 항목의 키.
  final List<String> items;
}
