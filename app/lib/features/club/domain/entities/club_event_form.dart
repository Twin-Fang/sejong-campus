import '../../../auth/domain/entities/avatar.dart';
import 'club.dart';

/// 행사의 참가비. [receipt]면 송금 캡처를 받는다.
typedef ClubEventFee = ({
  int amount,
  String bank,
  String accountNumber,
  String accountHolder,
  DateTime until,
  bool receipt,
});

/// 행사의 참석 신청서. [fee]가 없으면 참가비를 받지 않는다.
typedef ClubEventForm = ({List<RecruitQuestion> questions, ClubEventFee? fee});

/// 참가비를 냈는지. again은 캡처를 다시 기다리고, unpaid는 확인할 캡처가 없다.
enum ClubPaymentStatus {
  unpaid('내지 않음', 'UNPAID'),
  waiting('확인 전', 'WAITING'),
  again('다시 기다려요', 'AGAIN'),
  paid('냈어요', 'PAID');

  const ClubPaymentStatus(this.label, this.code);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;

  /// 아직 내지 않아 계좌를 보이고 다시 알리는 상태.
  bool get isOwed => this == unpaid || this == again;
}

/// [reason]은 캡처를 다시 올려야 하는 까닭이고, [receiptId]는 올린 캡처다.
typedef ClubPayment = ({ClubPaymentStatus status, int amount, String? reason, String? receiptId});

/// 내가 낸 신청서. [submittedAt]이 없으면 운영진이 취소해 참가비 기록만 남은 것이다.
typedef MyEventApplication = ({DateTime? submittedAt, Map<String, List<String>> answers, ClubPayment? payment});

/// 신청한 사람의 지금. canceled와 withdrawn은 참가비 기록만 남아 있다.
enum ClubApplicantState {
  active('', 'ACTIVE'),
  left('동아리에서 나갔어요', 'LEFT'),
  canceled('신청을 취소했어요', 'CANCELED'),
  withdrawn('탈퇴했어요', 'WITHDRAWN');

  const ClubApplicantState(this.label, this.code);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;
}

/// 운영진이 보는 신청 하나. 탈퇴했으면 이름과 [payment]만 있다.
typedef ClubApplicant = ({
  String id,
  ClubApplicantState state,
  String name,
  String? studentId,
  String? major,
  String? grade,
  ProfileFace? avatar,

  /// 지금 속한 동아리. 나갔으면 없다.
  String? clubName,
  DateTime? submittedAt,
  Map<String, List<String>> answers,
  ClubPayment? payment,
});

/// [collected]는 모인 금액이고, [unanswered]는 우리 동아리에서 답하지 않은 사람 수다.
typedef ClubEventApplicants = ({
  String name,
  bool canceled,
  bool answerOpen,
  ClubEventForm form,
  int collected,
  int unanswered,
  DateTime? remindedOn,
  DateTime? feeRemindedOn,
  List<ClubApplicant> applicants,
});

/// 다시 쓸 수 있는 지난 신청서.
typedef PastEventForm = ({String name, DateTime startsAt, List<RecruitQuestion> questions});

/// 신청에 붙은 사진. [applicant]가 없으면 내가 올린 것이다.
typedef EventPhotoKey = ({({String clubId, String eventId, String id})? applicant, String fileId});
