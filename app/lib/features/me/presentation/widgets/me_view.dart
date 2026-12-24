/// 내 정보에서 한 줄을 눌러 여는 화면.
enum MeView {
  time('시간표'),
  grades('성적과 졸업 요건'),
  competency('역량 점수'),
  community('커뮤니티 활동'),
  account('프로필');

  const MeView(this.title);

  final String title;
}
