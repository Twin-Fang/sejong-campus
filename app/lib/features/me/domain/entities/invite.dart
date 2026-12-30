/// 내 초대 코드와 링크([path]). [friends]와 [received]는 가입한 친구의 수와 받은 크레딧이고, 관리자가 회수한 초대는 빠져 있다.
/// 금액이 0이면 지금은 주지 않는다.
typedef Invite = ({String code, String path, int friends, int received, int inviterAmount, int inviteeAmount});
