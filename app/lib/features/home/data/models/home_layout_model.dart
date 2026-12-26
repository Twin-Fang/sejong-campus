import '../../../menu/domain/entities/app_feature.dart';
import '../../domain/entities/home_layout.dart';

/// 서버의 HomeLayout. 이 버전의 앱이 모르는 값은 빼고, 저장한 뒤에 생긴 구역은 끝에 붙인다. 오늘의 할 일과 과목 마감은 급한 것이라 맨 앞에 넣는다.
HomeLayout homeLayoutFromJson(Map<String, dynamic> json) {
  final topics = _known(json['topics'], HomeTopic.values);
  final areas = _known(json['sections'], HomeArea.values);
  return HomeLayout(
    topics: topics.isEmpty ? const [HomeTopic.forYou] : topics,
    areas: {
      for (final urgent in const [HomeArea.todos, HomeArea.courses])
        if (!areas.contains(urgent)) urgent,
      ...areas,
      ...HomeArea.values,
    }.toList(),
    hidden: _known(json['hiddenSections'], HomeArea.values).toSet(),
    shortcuts: _known(json['shortcuts'], AppFeature.values),
  );
}

Map<String, Object?> homeLayoutToJson(HomeLayout layout) => {
  'topics': [for (final topic in layout.topics) topic.name],
  'sections': [for (final area in layout.areas) area.name],
  'hiddenSections': [for (final area in layout.hidden) area.name],
  'shortcuts': [for (final feature in layout.shortcuts) feature.name],
};

List<T> _known<T extends Enum>(Object? names, List<T> values) {
  final byName = values.asNameMap();
  return [for (final name in names! as List<dynamic>) ?byName[name]];
}
