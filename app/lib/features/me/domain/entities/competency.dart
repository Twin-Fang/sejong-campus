/// 두드림 역량 점수. 동의했지만 아직 받지 못했으면 [result]가 null이다.
class Competency {
  const Competency({required this.consented, this.result});

  final bool consented;
  final CompetencyResult? result;
}

typedef CompetencyResult = ({
  num total,
  List<CompetencyScore> scores,

  /// 비교할 회원이 적으면 null이다.
  Ranking? ranking,

  /// 비교할 회원이 모인 기준만 있다.
  List<CompetencyAverage> averages,
});

typedef CompetencyScore = ({String name, num mine});

/// [gapToNext]는 1등이면 null이다.
typedef Ranking = ({int topPercent, int memberCount, int? gapToNext});

enum AverageBase {
  all('전체 회원'),
  major('우리 학과'),
  grade('같은 학년');

  const AverageBase(this.label);

  final String label;
}

typedef CompetencyAverage = ({AverageBase base, int memberCount, Map<String, num> values});
