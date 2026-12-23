/// 다른 학생의 프로필을 신고하는 이유. 서버의 ReportReason과 이름이 같다.
enum ReportReason {
  abuse('욕설이나 비방이에요'),
  spam('광고나 도배예요'),
  privacy('개인정보가 들어 있어요'),
  sexual('음란하거나 불쾌해요'),
  other('다른 이유가 있어요');

  const ReportReason(this.label);

  final String label;
}
