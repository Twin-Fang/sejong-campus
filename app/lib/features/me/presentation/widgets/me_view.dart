/// 내 정보에서 한 줄을 눌러 여는 화면.
enum MeView {
  profile('프로필'),
  time('시간표'),
  grades('성적과 졸업 요건'),
  finance('장학금과 등록금'),
  competency('역량 점수'),
  community('커뮤니티 활동'),
  account('학적과 관심 분야'),
  careerGoal('하고 싶은 일');

  const MeView(this.title);

  final String title;
}
