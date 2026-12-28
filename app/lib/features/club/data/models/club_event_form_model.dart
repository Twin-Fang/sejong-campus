import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/club_event_form.dart';
import 'club_model.dart';

final _paymentStatuses = {for (final status in ClubPaymentStatus.values) status.code: status};
final _states = {for (final state in ClubApplicantState.values) state.code: state};

/// 서버의 ClubEventFormResponse.
ClubEventForm clubEventFormFromJson(Map<String, dynamic> json) {
  final fee = json['fee'] as Map<String, dynamic>?;
  return (
    questions: [for (final row in json['questions'] as List) questionFromJson(row as Map<String, dynamic>)],
    fee: fee == null
        ? null
        : (
            amount: fee['amount'] as int,
            bank: fee['bank'] as String,
            accountNumber: fee['accountNumber'] as String,
            accountHolder: fee['accountHolder'] as String,
            until: DateTime.parse(fee['until'] as String),
            receipt: fee['receipt'] as bool,
          ),
  );
}

ClubPayment? _paymentFromJson(Object? json) => json is Map<String, dynamic>
    ? (
        status: _paymentStatuses[json['status']] ?? ClubPaymentStatus.waiting,
        amount: json['amount'] as int,
        reason: json['reason'] as String?,
        receiptId: json['receiptId'] as String?,
      )
    : null;

/// 질문의 id마다 고르거나 적은 것.
Map<String, List<String>> answersFromJson(Object? rows) => {
  for (final row in (rows as List).cast<Map<String, dynamic>>())
    row['questionId'] as String: (row['values'] as List).cast<String>(),
};

/// 서버의 RecruitApplicationRequest.Answer들.
List<Map<String, dynamic>> answersJson(Map<String, List<String>> answers) => [
  for (final MapEntry(:key, :value) in answers.entries) {'questionId': key, 'values': value},
];

/// 서버의 MyEventApplicationResponse.
MyEventApplication myEventApplicationFromJson(Map<String, dynamic> json) => (
  submittedAt: dateFromJson(json['submittedAt']),
  answers: answersFromJson(json['answers']),
  payment: _paymentFromJson(json['payment']),
);

/// 서버의 ClubEventApplicationsResponse.
ClubEventApplicants clubEventApplicantsFromJson(Map<String, dynamic> json) => (
  name: json['name'] as String,
  canceled: json['canceled'] as bool,
  answerOpen: json['answerOpen'] as bool,
  form: clubEventFormFromJson(json['form'] as Map<String, dynamic>),
  collected: json['collected'] as int,
  unanswered: json['unanswered'] as int,
  remindedOn: dateFromJson(json['remindedOn']),
  feeRemindedOn: dateFromJson(json['feeRemindedOn']),
  applicants: [
    for (final row in (json['applicants'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        // 모르는 상태면 다시 알릴 수 없는 쪽으로 본다
        state: _states[row['state']] ?? ClubApplicantState.left,
        name: row['name'] as String,
        studentId: row['studentId'] as String?,
        major: row['major'] as String?,
        grade: row['grade'] as String?,
        avatar: row['avatar'] == null ? null : faceOf(row['avatar'], row['photoUrl']),
        clubName: row['clubName'] as String?,
        submittedAt: dateFromJson(row['submittedAt']),
        answers: answersFromJson(row['answers']),
        payment: _paymentFromJson(row['payment']),
      ),
  ],
);

/// 서버의 PastEventFormResponse.
PastEventForm pastEventFormFromJson(Map<String, dynamic> json) => (
  name: json['name'] as String,
  startsAt: DateTime.parse(json['startsAt'] as String),
  questions: [for (final row in json['questions'] as List) questionFromJson(row as Map<String, dynamic>)],
);

/// 서버의 ClubEventFormRequest.
Map<String, dynamic>? eventFormJson(ClubEventForm? form) {
  if (form == null) return null;
  final fee = form.fee;
  return {
    'questions': questionsJson(form.questions),
    'fee': fee == null
        ? null
        : {
            'amount': fee.amount,
            'bank': fee.bank,
            'accountNumber': fee.accountNumber,
            'accountHolder': fee.accountHolder,
            'until': fee.until.toUtc().toIso8601String(),
            'receipt': fee.receipt,
          },
  };
}
