package com.twinfang.sejongcampus.common.core;

/** 학생이 누르는 주소라 https만 받는다. 상품 링크만 http도 받는다. @가 든 주소는 다른 사이트처럼 보일 수 있어 받지 않는다 */
public final class WebLink {

  private static final String AFTER_SCHEME = "://[A-Za-z0-9.-]+\\.[A-Za-z]{2,}(:[0-9]+)?([/?#]\\S*)?";
  public static final String PATTERN = "https" + AFTER_SCHEME;
  public static final String MESSAGE = "https://로 시작하는 주소를 적어 주세요.";
  public static final String HTTP_PATTERN = "https?" + AFTER_SCHEME;
  public static final String HTTP_MESSAGE = "http://나 https://로 시작하는 주소를 적어 주세요.";

  private WebLink() {
  }

  public static String blankToNull(String url) {
    return url == null || url.isBlank() ? null : url.strip();
  }
}
