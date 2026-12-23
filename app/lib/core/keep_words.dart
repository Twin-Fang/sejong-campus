final _insideWord = RegExp(r'(?<=[가-힣0-9])(?=[가-힣.,!?)])');

/// 한글 줄바꿈을 띄어쓰기에서만 하게 하고 숫자와 단위도 붙여 둔다. Flutter는 한글을 글자마다 끊어서 글자 사이에 줄이 안 바뀌는 문자(U+2060)를 넣는다.
String keepWords(String text) => text.replaceAll(_insideWord, '\u2060');
