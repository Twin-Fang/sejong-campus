import 'dart:typed_data';

import '../../../home/domain/entities/home_layout.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../entities/avatar.dart';
import '../entities/introduction.dart';
import '../entities/me.dart';
import '../entities/profile.dart';
import '../entities/public_profile.dart';
import '../entities/report_reason.dart';
import '../entities/signup_draft.dart';

/// 로그인과 내 계정. 실패하면 AppException을 던진다.
abstract interface class AuthRepository {
  /// 로그인했으면 null, 처음 온 학생이면 동의를 받아야 하는 [SignupDraft]를 준다.
  Future<SignupDraft?> login(String studentId, String password);

  /// [agreed]가 false면 서버가 받아 둔 값을 버린다. true면 가입하고 로그인한다.
  Future<void> signup(
    String ticket, {
    required bool agreed,
    List<NoticeCategory> interests = const [],
    String careerGoal = '',
    Map<ProfileField, ProfileEntry> profile = const {},
    String inviteCode = '',
  });

  /// 가입하기 전에 친구의 초대 코드가 맞는지 본다. amount는 처음 가입하면 받는 크레딧이다.
  Future<({bool valid, int amount})> checkInviteCode(String code);

  /// 로그인하지 않았으면 null.
  Future<Me?> getMe();

  /// 직접 적는 값 하나를 고친다. [entry]가 null이면 지운다. 고친 뒤의 내 정보를 돌려준다.
  Future<Me> saveProfile(ProfileField field, ProfileEntry? entry);

  /// 하고 싶은 일을 고친다. null이면 지운다.
  Future<Me> saveCareerGoal(String? goal);

  /// 캐릭터를 바꾸고 바뀐 내 정보를 돌려준다.
  Future<Me> saveAvatar(Avatar avatar);

  /// 자른 사진([jpg])을 올리고 바뀐 내 정보를 돌려준다.
  Future<Me> savePhoto(Uint8List jpg);

  /// 사진을 지우면 고른 캐릭터가 보인다.
  Future<Me> deletePhoto();

  /// [path]는 서버가 준 사진의 주소다. 지운 사진이면 404다.
  Future<Uint8List> getPhoto(String path);

  Future<Me> saveIntroduction(Introduction introduction);

  /// 꾸민 홈을 저장하고 바뀐 내 정보를 돌려준다.
  Future<Me> saveHomeLayout(HomeLayout layout);

  /// 다른 학생이 학번이나 이름으로 나를 찾을 수 있게 할지. 바뀐 내 정보를 돌려준다.
  Future<Me> saveSearchable(bool searchable);

  /// 비공개이거나 없는 학생이면 404다.
  Future<PublicProfile> getPublicProfile(String memberId);

  /// 다른 학생의 공개 프로필을 신고한다.
  Future<void> reportProfile(String memberId, ReportReason reason);

  /// 서버에 닿지 못해도 이 기기의 로그인은 지운다.
  Future<void> logout();

  Future<void> withdraw();
}
