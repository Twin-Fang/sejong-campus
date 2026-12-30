import 'package:dio/dio.dart';

import '../../../../core/data/calendar_data_source.dart';
import '../../../../core/network/dio_exception_mapper.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/competency.dart';
import '../../domain/entities/credit.dart';
import '../../domain/entities/eligible.dart';
import '../../domain/entities/invite.dart';
import '../../domain/entities/mission.dart';
import '../../domain/entities/school_record.dart';
import '../../domain/entities/timetable.dart';
import '../../domain/repositories/me_repository.dart';
import '../datasources/me_remote_data_source.dart';
import '../models/me_models.dart';

class MeRepositoryImpl implements MeRepository {
  const MeRepositoryImpl(this._remote, this._calendar);

  final MeRemoteDataSource _remote;
  final CalendarDataSource _calendar;

  @override
  Future<Eligible> getEligible() => _guard(() async {
    final activity = _remote.getActivity();
    final recommendations = _remote.getRecommendations();
    // 둘 다 기다려야 먼저 실패한 쪽이 아닌 요청의 오류가 새지 않는다
    await Future.wait<Object>([activity, recommendations]);
    return eligibleFromJson(await activity, await recommendations);
  });

  @override
  Future<void> addInterest(NoticeCategory category) => _guard(() => _remote.addInterest(category.name.toUpperCase()));

  @override
  Future<void> removeInterest(NoticeCategory category) =>
      _guard(() => _remote.removeInterest(category.name.toUpperCase()));

  @override
  Future<Academic> getAcademic() => _guard(() async => academicFromJson(await _remote.getAcademic()));

  @override
  Future<Academic> receiveAcademic(String password) =>
      _guard(() async => academicFromJson(await _remote.receiveAcademic(password)));

  @override
  Future<void> withdrawAcademicConsent() => _guard(_remote.withdrawAcademicConsent);

  @override
  Future<SchoolFinance> getFinance() => _guard(() async => financeFromJson(await _remote.getFinance()));

  @override
  Future<CurrentGrades> getCurrentGrades() =>
      _guard(() async => currentGradesFromJson(await _remote.getCurrentGrades()));

  @override
  Future<GraduationPlan> getGraduationPlan() =>
      _guard(() async => graduationPlanFromJson(await _remote.getGraduationPlan()));

  @override
  Future<NextCourses> getNextCourses() => _guard(() async => nextCoursesFromJson(await _remote.getNextCourses()));

  @override
  Future<Credit> getCredit(int page) => _guard(() async => creditFromJson(await _remote.getCredit(page)));

  @override
  Future<Invite> getInvite() => _guard(() async => inviteFromJson(await _remote.getInvite()));

  @override
  Future<MissionBoard> getMissions() => _guard(() async => missionBoardFromJson(await _remote.getMissions()));

  @override
  Future<int> claimMission(String? id) => _guard(() async => (await _remote.claimMission(id))['amount'] as int);

  @override
  Future<void> openMissionLink(String id) => _guard(() => _remote.openMissionLink(id));

  @override
  Future<void> enterMissionCode(String id, String code) => _guard(() => _remote.enterMissionCode(id, code));

  @override
  Future<Competency> getCompetency() => _guard(() async => competencyFromJson(await _remote.getCompetency()));

  @override
  Future<void> consentCompetency() => _guard(_remote.consentCompetency);

  @override
  Future<List<CalendarRow>> getCalendar() async => [
    for (final row in await _calendar.getRows())
      (title: (row as Map<String, dynamic>)['title'] as String, from: row['from'] as String),
  ];

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
