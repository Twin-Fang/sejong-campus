final phonePattern = RegExp(r'^01\d-\d{3,4}-\d{4}$');

/// 어떻게 적어도 010-1234-5678 꼴로 바꾼다. 자릿수가 다르면 숫자만 남는다.
String dashed(String value) => value
    .replaceAll(RegExp(r'\D'), '')
    .replaceFirstMapped(RegExp(r'^(\d{3})(\d{3,4})(\d{4})$'), (m) => '${m[1]}-${m[2]}-${m[3]}');
