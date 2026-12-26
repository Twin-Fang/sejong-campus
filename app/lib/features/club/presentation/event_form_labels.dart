import '../../../core/format.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/club.dart';
import '../domain/entities/club_event_form.dart';
import '../domain/entities/club_office.dart';
import 'club_labels.dart';

// 참석 신청서와 참가비의 글. 웹(web/lib/eventForm.ts)과 같다.
String wonText(int amount) => '${commaText(amount)}원';

/// 캡처를 다시 올려야 하는 까닭.
const receiptReasons = ['금액이 달라요', '보낸 사람 이름이 달라요', '캡처가 흐려서 읽기 어려워요', '다른 사진이에요'];

/// 내 참가비의 지금 상태.
({String title, String about}) myPaymentText(ClubPayment payment, ClubEventFee fee) => switch (payment.status) {
  ClubPaymentStatus.paid => (title: '참가비를 냈어요', about: '확인이 끝났어요. 행사에서 만나요.'),
  ClubPaymentStatus.waiting => (title: '참가비를 확인하고 있어요', about: '확인하면 알려 드릴게요.'),
  ClubPaymentStatus.again => (title: '캡처를 다시 올려 주세요', about: payment.reason ?? ''),
  ClubPaymentStatus.unpaid => (
    title: '참가비를 보내 주세요',
    about: fee.receipt ? '보낸 뒤 캡처를 올려 주세요. 현금으로 냈으면 운영진이 확인하고 표시해요.' : '보내면 운영진이 확인하고 알려 드려요.',
  ),
};

/// 신청한 사람을 참가비 상태로 고른다. 이름은 화면 주소에도 쓴다.
enum PaymentFilter {
  all('모두'),
  waiting('확인 전'),
  paid('냈음'),
  unpaid('내지 않음');

  const PaymentFilter(this.label);

  final String label;

  static PaymentFilter of(String? name) => values.asNameMap()[name] ?? all;

  List<ClubApplicant> pick(List<ClubApplicant> applicants) => [
    for (final it in applicants)
      if (switch (this) {
        all => true,
        waiting => it.payment?.status == ClubPaymentStatus.waiting,
        paid => it.payment?.status == ClubPaymentStatus.paid,
        unpaid => it.payment?.status.isOwed ?? false,
      })
        it,
  ];
}

/// 다시 알리면 받을 사람 수. 동아리에서 나갔거나 취소한 사람에게는 알리지 않는다.
int unpaidCount(List<ClubApplicant> applicants) =>
    PaymentFilter.unpaid.pick(applicants).where((it) => it.state == ClubApplicantState.active).length;

/// 표시한 뒤에 볼, 확인을 기다리는 다음 사람. 뒤에 없으면 앞에서 찾는다.
ClubApplicant? nextWaiting(List<ClubApplicant> queue, String id) {
  final at = queue.indexWhere((it) => it.id == id);
  return PaymentFilter.waiting.pick([...queue.skip(at + 1), ...queue.take(at)]).firstOrNull;
}

/// 캡처를 받는 행사에서 캡처 없이 냈다고 표시한 사람인지.
bool isCash(ClubApplicant it, ClubEventApplicants found) =>
    it.state != ClubApplicantState.withdrawn &&
    (found.form.fee?.receipt ?? false) &&
    it.payment?.status == ClubPaymentStatus.paid &&
    it.payment?.receiptId == null;

String applicantWhen(ClubApplicant it) => [
  if (it.submittedAt case final at?) '${whenText(at)}에 신청했어요',
  if (it.state.label.isNotEmpty) it.state.label,
].join(' · ');

/// 캡처 자리가 비었을 때의 글.
String noReceiptText(ClubApplicant it, ClubEventApplicants found) {
  if (it.state == ClubApplicantState.withdrawn) return '탈퇴해서 캡처와 답을 지웠어요. 참가비 기록만 남아 있어요.';
  if (!(found.form.fee?.receipt ?? false)) return '캡처 없이 받는 행사예요. 계좌에서 확인한 뒤 표시해 주세요.';
  return isCash(it, found) ? '캡처 없이 냈다고 표시했어요.' : '캡처를 올리면 여기에 보여요. 현금으로 받았다면 바로 표시할 수 있어요.';
}

List<RecruitAnswered> toAnswered(List<RecruitQuestion> questions, Map<String, List<String>> answers) => [
  for (final question in questions) (question: question, values: answers[question.id] ?? const []),
];

/// 학번, 학과, 학년, (여러 동아리가 함께하면) 동아리, 신청한 때.
String applicantAbout(ClubApplicant it, {required bool together}) =>
    [?it.studentId, ?it.major, ?gradeText(it.grade), if (together) ?it.clubName, applicantWhen(it)].join(' · ');
