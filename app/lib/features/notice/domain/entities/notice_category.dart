/// 공지 분류. 순서와 이름은 웹(web/lib/interests.ts)과 같다.
enum NoticeCategory {
  academic('학사'),
  scholarship('장학금'),
  contest('공모전·해커톤'),
  extracurricular('비교과 프로그램'),
  exchange('해외연수·교환학생'),
  internship('현장실습·인턴십'),
  research('교내 연구'),
  club('동아리·스터디'),
  startup('창업 지원'),
  education('교육·자격증'),
  activity('대외활동·봉사'),
  general('일반');

  const NoticeCategory(this.label);

  final String label;
}
