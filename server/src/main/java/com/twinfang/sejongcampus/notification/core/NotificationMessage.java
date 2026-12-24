package com.twinfang.sejongcampus.notification.core;

import java.util.List;
import java.util.UUID;

/**
 * 보낼 알림 하나. 같은 key로는 한 학생에게 한 번만 알린다.
 * path는 눌렀을 때 열 화면이고, 앱에 그 화면이 없으면 웹에서 연다. null이면 알림 상세를 연다
 */
public record NotificationMessage(NotificationDomain domain, String key, String title, String body, String path, List<UUID> noticeIds) {

  public static NotificationMessage of(NotificationDomain domain, String key, String title, String body, String path) {
    return new NotificationMessage(domain, key, title, body, path, List.of());
  }

  /** 공지가 하나면 그 공지를, 여러 개면 알림 상세를 연다 */
  public static NotificationMessage ofNotices(NotificationDomain domain, String key, String title, String body, List<UUID> noticeIds) {
    return new NotificationMessage(domain, key, title, body, noticeIds.size() == 1 ? "/notices/" + noticeIds.getFirst() : null, noticeIds);
  }
}
