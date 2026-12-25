/// 교수와 연구실. 학과 페이지에 없는 값은 빈 문자열이고 [homepageUrl]과 [phdkimUrl]만 null이다.
class Professor {
  const Professor({
    required this.id,
    required this.name,
    required this.position,
    required this.departments,
    required this.major,
    required this.researchField,
    required this.office,
    required this.sourceUrl,
    this.homepageUrl,
    this.phdkimUrl,
  });

  final String id;
  final String name;
  final String position;
  final List<String> departments;
  final String major;
  final String researchField;
  final String office;
  final String? homepageUrl;
  final String sourceUrl;
  final String? phdkimUrl;
}
