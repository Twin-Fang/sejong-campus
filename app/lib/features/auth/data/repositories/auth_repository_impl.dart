import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_exception_mapper.dart';
import '../../../../core/network/session_store.dart';
import '../../../../core/push/push_device.dart';
import '../../../home/data/models/home_layout_model.dart';
import '../../../home/domain/entities/home_layout.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/avatar.dart';
import '../../domain/entities/introduction.dart';
import '../../domain/entities/me.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/public_profile.dart';
import '../../domain/entities/report_reason.dart';
import '../../domain/entities/signup_draft.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/me_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._session, this._pushDevice);

  final AuthRemoteDataSource _remote;
  final SessionStore _session;
  final PushDevice _pushDevice;

  @override
  Future<SignupDraft?> login(String studentId, String password) => _guard(() async {
    final json = await _remote.login(studentId, password);
    if (json['status'] != 'CONSENT_REQUIRED') return null;
    return SignupDraft(ticket: json['ticket'] as String, items: (json['items'] as List<dynamic>).cast<String>());
  });

  @override
  Future<void> signup(
    String ticket, {
    required bool agreed,
    List<NoticeCategory> interests = const [],
    String careerGoal = '',
    Map<ProfileField, ProfileEntry> profile = const {},
    String inviteCode = '',
  }) => _guard(
    () => _remote.signup({
      'ticket': ticket,
      'agreed': agreed,
      'interests': [for (final interest in interests) interest.name.toUpperCase()],
      'careerGoal': careerGoal,
      'profile': profileToJson(profile),
      if (inviteCode.isNotEmpty) 'inviteCode': inviteCode,
    }),
  );

  @override
  Future<({bool valid, int amount})> checkInviteCode(String code) => _guard(() async {
    final json = await _remote.checkInviteCode(code);
    return (valid: json['valid'] as bool, amount: json['amount'] as int);
  });

  @override
  Future<Me?> getMe() async {
    try {
      return await _guard(() async => meFromJson(await _remote.getMe()));
    } on AppException catch (error) {
      if (error.statusCode == 401) return null;
      rethrow;
    }
  }

  @override
  Future<Me> saveProfile(ProfileField field, ProfileEntry? entry) =>
      _guard(() async => meFromJson(await _remote.patchProfile(profileToJson({field: entry}))));

  @override
  Future<Me> saveCareerGoal(String? goal) =>
      _guard(() async => meFromJson(await _remote.patchProfile({'careerGoal': goal})));

  @override
  Future<Me> saveAvatar(Avatar avatar) => _guard(() async => meFromJson(await _remote.putAvatar(avatar.code)));

  @override
  Future<Me> savePhoto(Uint8List jpg) =>
      _guard(() async => meFromJson(await _remote.putPhoto(await _remote.uploadPhoto(jpg))));

  @override
  Future<Me> deletePhoto() => _guard(() async => meFromJson(await _remote.deletePhoto()));

  @override
  Future<Uint8List> getPhoto(String path) => _guard(() => _remote.getPhoto(path));

  @override
  Future<Me> saveIntroduction(Introduction introduction) =>
      _guard(() async => meFromJson(await _remote.putIntroduction(introductionToJson(introduction))));

  @override
  Future<Me> saveHomeLayout(HomeLayout layout) =>
      _guard(() async => meFromJson(await _remote.putHomeLayout(homeLayoutToJson(layout))));

  @override
  Future<Me> saveSearchable(bool searchable) => _guard(() async => meFromJson(await _remote.putSearchable(searchable)));

  @override
  Future<PublicProfile> getPublicProfile(String memberId) =>
      _guard(() async => publicProfileFromJson(await _remote.getPublicProfile(memberId)));

  @override
  Future<void> reportProfile(String memberId, ReportReason reason) =>
      _guard(() => _remote.reportProfile(memberId, reason.name.toUpperCase()));

  @override
  Future<void> logout() async {
    try {
      await _guard(() => _remote.logout(_pushDevice.token));
    } finally {
      // 로그인은 기기의 쿠키가 전부라 지우면 로그아웃이다
      if (!await _session.save(null)) {
        throw const AppException(reason: 'SESSION_NOT_CLEARED', message: '이 기기에 로그인 정보가 남았어요. 다시 로그인한 뒤 로그아웃해 주세요.');
      }
    }
  }

  @override
  Future<void> withdraw() => _guard(() async {
    await _remote.deleteMe();
    await _session.save(null);
  });

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
