/// 내가 연결한 AI 앱 하나. [name]은 앱이 스스로 적은 이름이라 [host]와 함께 보인다. 쓴 적이 없으면 [lastUsedAt]이 null이다.
typedef AiConnection = ({String id, String name, String host, DateTime createdAt, DateTime? lastUsedAt});

const _localHosts = {'localhost', '127.0.0.1', '[::1]'};

/// 학생의 컴퓨터에서 도는 앱인지.
bool isLocalHost(String host) => _localHosts.contains(host);
