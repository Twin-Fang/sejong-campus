import '../../domain/entities/showcase.dart';

final _categories = ShowcaseCategory.values.asNameMap();
final _statuses = ShowcaseStatus.values.asNameMap();

/// 서버의 ShowcaseResponse. 앱이 모르는 분야는 기타로 본다.
Showcase showcaseFromJson(Map<String, dynamic> json) {
  final image = json['image'] as Map<String, dynamic>?;
  return Showcase(
    id: json['id'] as String,
    name: json['name'] as String,
    summary: json['summary'] as String,
    description: json['description'] as String,
    category: _categories[(json['category'] as String).toLowerCase()] ?? ShowcaseCategory.etc,
    maker: json['maker'] as String,
    color: json['color'] as String,
    webUrl: json['webUrl'] as String?,
    appUrl: json['appUrl'] as String?,
    imageId: image?['id'] as String?,
    imageUrl: image?['url'] as String?,
  );
}

/// 서버의 ShowcaseListResponse.
ShowcaseList showcaseListFromJson(Map<String, dynamic> json) {
  final ad = json['ad'] as Map<String, dynamic>?;
  return ShowcaseList(
    ad: ad == null
        ? null
        : ShowcaseAd(id: ad['id'] as String, showcase: showcaseFromJson(ad['showcase'] as Map<String, dynamic>)),
    showcases: [for (final row in json['showcases'] as List) showcaseFromJson(row as Map<String, dynamic>)],
  );
}

/// 서버의 MyShowcaseResponse.
MyShowcase myShowcaseFromJson(Map<String, dynamic> json) => MyShowcase(
  showcase: showcaseFromJson(json['showcase'] as Map<String, dynamic>),
  status: _statuses[(json['status'] as String).toLowerCase()]!,
  rejectReason: json['rejectReason'] as String?,
);

/// 서버의 ShowcaseRequest.
Map<String, dynamic> showcaseRequestJson(ShowcaseDraft draft) => {
  'name': draft.name,
  'summary': draft.summary,
  'description': draft.description,
  'category': draft.category?.name.toUpperCase(),
  'maker': draft.maker,
  'webUrl': draft.webUrl,
  'appUrl': draft.appUrl,
  'color': draft.color,
  'imageFileId': draft.imageFileId,
};
