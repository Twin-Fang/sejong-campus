/// 반올림해서 세 자리마다 쉼표를 찍는다. 점수와 크레딧에 쓴다.
String commaText(num value) => '${value.round()}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
