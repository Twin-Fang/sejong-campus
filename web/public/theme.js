// 첫 그림 전에 보기(밝게·어둡게)를 정한다. 저장한 값이 없으면 기기 설정을 따른다.
(function () {
  var dark = false;
  try {
    var t = localStorage.getItem('cg_theme');
    dark = t ? t === 'dark' : matchMedia('(prefers-color-scheme: dark)').matches;
  } catch { /* 저장이 막힌 브라우저에서는 기기 설정도 읽지 못하면 밝게 본다 */ }
  document.documentElement.dataset.seedColorMode = dark ? 'dark-only' : 'light-only';
})();
