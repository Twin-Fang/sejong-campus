/// 답변을 신고하는 이유. 이름은 웹과 같고 서버에는 대문자로 보낸다.
enum AnswerReportReason {
  wrong('내용이 틀려요'),
  outdated('지난 정보예요'),
  inappropriate('부적절한 말이 있어요'),
  privacy('개인정보가 보여요'),
  other('다른 이유예요');

  const AnswerReportReason(this.label);

  final String label;
}
