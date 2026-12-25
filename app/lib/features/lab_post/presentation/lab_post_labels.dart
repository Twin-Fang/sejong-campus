import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/lab_post.dart';

// 웹(web/lib/labpost.ts)과 같은 글이다.

extension LabPostTypeLabel on LabPostType {
  String get label => switch (this) {
    LabPostType.recruit => '모집',
    LabPostType.promotion => '홍보',
  };
}

extension LabTargetLabel on LabTarget {
  String get label => switch (this) {
    LabTarget.undergraduate => '학부연구생',
    LabTarget.master => '석사',
    LabTarget.doctor => '박사',
  };
}

extension LabPostText on LabPost {
  String get stateText => switch (state) {
    null => LabPostType.promotion.label,
    RecruitState.notYet => '모집 전',
    RecruitState.closed => '마감',
    RecruitState.open => endsOn == null ? '상시 모집' : '모집 중',
  };

  String get targetText => [for (final target in targets) target.label].join(', ');

  String get periodText => startsOn == null && endsOn == null ? '상시 모집' : periodLabel(startsOn, endsOn);
}
