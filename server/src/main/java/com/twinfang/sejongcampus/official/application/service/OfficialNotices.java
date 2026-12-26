package com.twinfang.sejongcampus.official.application.service;

import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository.Operator;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialFollowRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

/** 공식 계정이 보내는 알림. 트랜잭션 안에서 부르면 저장된 뒤에 나간다 */
@Component
@RequiredArgsConstructor
public class OfficialNotices {

  private static final String PATH = "/community/accounts";

  private final OfficialAccountRepository accountRepository;
  private final OfficialFollowRepository followRepository;
  private final ApplicationEventPublisher eventPublisher;

  /** 새 글 알림을 켠 학생에게 보낸다. 글을 지워도 알림함에 남지 않게 내용을 적지 않는다 */
  public void notifyPosted(OfficialAccount account, UUID postId, UUID uploaderId) {
    eventPublisher.publishEvent(new GroupNotificationRequested(followRepository.findReceivers(account.id(), uploaderId), NotificationKind.OFFICIAL_POST,
        "OFFICIAL_POST:" + postId, account.name() + "에 새 글이 올라왔어요", "사진을 열어 확인해 보세요.", "/community/feed/" + postId));
  }

  /** 맡은 학생 모두에게 보낸다 */
  public void notifyOperators(OfficialAccount account, String title, String body) {
    publish(accountRepository.findOperators(account.id()).stream().map(Operator::memberId).toList(), title, body, PATH + "/" + account.id());
  }

  /** 제휴의 소식을 맡은 학생 모두에게 보낸다. 같은 key는 한 번만 간다 */
  public void notifyDeal(OfficialAccount account, String key, String title, String body) {
    eventPublisher.publishEvent(new GroupNotificationRequested(accountRepository.findOperators(account.id()).stream().map(Operator::memberId).toList(),
        NotificationKind.OFFICIAL_ACCOUNT, key, title, body, PATH + "/" + account.id() + "?tab=deals"));
  }

  void notifyAdded(OfficialAccount account, UUID memberId) {
    publish(List.of(memberId), account.name() + " 운영자가 됐어요", "글과 스토리를 단체 이름으로 올릴 수 있어요. 원하지 않으면 그만둘 수 있어요.",
        PATH + "/" + account.id());
  }

  void notifyRemoved(OfficialAccount account, UUID memberId) {
    publish(List.of(memberId), account.name() + " 운영자에서 빠졌어요", "이제 단체 이름으로 올릴 수 없어요. 내 계정은 그대로예요.", PATH);
  }

  void notifyLeader(OfficialAccount account, UUID memberId) {
    publish(List.of(memberId), account.name() + " 대표가 됐어요", "단체 이름으로 글을 올리고 운영자를 넣고 뺄 수 있어요.", PATH + "/" + account.id());
  }

  // 빠졌다가 다시 맡아도 알리도록 key를 매번 새로 만든다
  private void publish(List<UUID> memberIds, String title, String body, String path) {
    eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, NotificationKind.OFFICIAL_ACCOUNT, "OFFICIAL_ACCOUNT:" + UUID.randomUUID(),
        title, body, path));
  }
}
