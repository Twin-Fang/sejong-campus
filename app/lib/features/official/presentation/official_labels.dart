import '../../../core/errors/app_exception.dart';

// 웹(web/lib/official.ts)과 같은 주소다. 서버(OfficialNotices)가 알림에 넣는다
const accountsPath = '/community/accounts';

String accountPath(String id) => '$accountsPath/$id';

/// 단체의 이름으로 올릴 수 없게 됐다는 서버의 까닭. 운영자에서 빠졌거나 계정이 멈췄다.
bool isAccountLost(Object? error) =>
    error is AppException && const {'OFFICIAL_OPERATOR_ONLY', 'OFFICIAL_ACCOUNT_CLOSED'}.contains(error.reason);
