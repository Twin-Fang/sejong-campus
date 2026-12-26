/// 카카오맵이 준 가게. 약관 때문에 앱이 켜져 있는 동안의 메모리에만 두고, 기기 저장소, 로그, 이용 통계, 우리 서버, 주소에 남기지 않는다.
typedef Place = ({String placeId, String name, String address, double latitude, double longitude});

typedef PlacePage = ({List<Place> places, bool hasNext});

/// 우리가 저장하는 것. 이것으로 다시 찾는다. [query]는 가게를 고를 때 검색창에 직접 친 말이다.
typedef PlaceKey = ({String placeId, String query});

/// 저장한 가게를 다시 찾은 결과. [missing]은 카카오맵에 없는 것이고, [failed]는 답을 받지 못해 나중에 다시 물어볼 수 있는 것이다.
enum LiveState { found, missing, failed }

typedef LiveShop = ({String shopId, LiveState state, Place? place});
