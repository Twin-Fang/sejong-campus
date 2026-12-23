enum ConditionResult { match, mismatch, unknown }

enum Verdict { eligible, check, notEligible }

/// 지원 조건 하나. [basis]는 무엇과 견줬는지다.
class KnowledgeCondition {
  const KnowledgeCondition({
    required this.field,
    required this.text,
    required this.program,
    required this.result,
    required this.basis,
  });

  /// 서버의 조건 종류(GPA, LANGUAGE 등).
  final String field;
  final String text;
  final String? program;
  final ConditionResult? result;
  final String? basis;
}

/// 공지 상세 가운데 내 지식이 쓰는 값.
class KnowledgeDetail {
  const KnowledgeDetail({
    required this.closed,
    required this.analyzed,
    required this.verdict,
    required this.conditions,
    required this.submissions,
  });

  /// 마감됐거나 원문이 사라진 공지.
  final bool closed;

  /// false면 아직 원문에서 조건을 뽑지 않았다. 조건이 없다고 말하면 안 된다.
  final bool analyzed;
  final Verdict? verdict;
  final List<KnowledgeCondition> conditions;
  final List<String> submissions;
}
