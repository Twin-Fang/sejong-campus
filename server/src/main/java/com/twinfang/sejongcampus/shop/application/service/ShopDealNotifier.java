package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.official.application.service.OfficialNotices;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopDealRepository;
import java.time.LocalDate;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 제휴의 소식을 그 단체를 맡은 학생에게 알린다 */
@Component
@RequiredArgsConstructor
class ShopDealNotifier {

  private static final int DAYS_LEFT = 7;

  private final ShopDealRepository dealRepository;
  private final OfficialAccountRepository accountRepository;
  private final OfficialNotices officialNotices;

  // 그 시각에 서버를 배포하고 있어도 빠뜨리지 않게 낮 동안 여러 번 본다. 같은 끝나는 날은 한 번만 알린다
  @Scheduled(cron = "${app.shop.deal-cron:0 5/10 10-18 * * *}", zone = "Asia/Seoul")
  @Transactional
  public void notifyEnding() {
    dealRepository.findEnding(LocalDate.now(ShopDealManager.SEOUL).plusDays(DAYS_LEFT)).forEach(deal ->
        notify(deal.accountId(), "SHOP_DEAL_ENDING:" + deal.id() + ":" + deal.endsOn(), deal.name() + " 제휴가 " + DAYS_LEFT + "일 뒤에 끝나요",
            "더 이어 가려면 기간을 늘려 주세요."));
  }

  void notify(UUID accountId, String title, String body) {
    notify(accountId, "SHOP_DEAL:" + UUID.randomUUID(), title, body);
  }

  private void notify(UUID accountId, String key, String title, String body) {
    accountRepository.find(accountId).ifPresent(account -> officialNotices.notifyDeal(account, key, title, body));
  }
}
