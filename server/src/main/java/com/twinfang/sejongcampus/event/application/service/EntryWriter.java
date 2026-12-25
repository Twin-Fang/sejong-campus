package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryMethod;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Applied;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 받은 신청을 DB에 쓰고 받을 사람을 정한다. 모두 행사를 잠그고 해서 서버 두 대가 함께 켜져 있어도 겹치지 않는다 */
@Slf4j
@Component
@RequiredArgsConstructor
@Transactional
class EntryWriter {

  private final EntryEventRepository eventRepository;
  private final EntryRepository entryRepository;
  private final EntryMethods entryMethods;
  private final EntryNotices entryNotices;

  void save(UUID eventId, Collection<Applied> applied) {
    EntryEvent event = eventRepository.lock(eventId).orElse(null);
    if (event == null) {
      return;
    }
    boolean ranked = entryMethods.get(event.method()).immediate();
    entryRepository.save(eventId, applied, ranked, event.capacity());
    List<UUID> missing = entryRepository.findMissing(eventId, applied);
    if (!missing.isEmpty()) {
      renumber(event, applied, missing, ranked);
    }
  }

  /** 마감한 행사의 순서를 정한다. 한 번 정한 것은 다시 정하지 않는다 */
  void decide(UUID eventId) {
    EntryEvent event = eventRepository.lock(eventId).orElseThrow();
    EntryMethod method = entryMethods.get(event.method());
    if (event.decidedAt() != null || event.canceled() || method.immediate() || !event.closed()) {
      return;
    }
    entryRepository.excludeSuspended(eventId);
    List<UUID> entries = entryRepository.findUndecided(eventId);
    List<UUID> winners = entryRepository.decide(method.arrange(entries), event.capacity());
    eventRepository.markDecided(eventId, entries.size());
    entryNotices.notifyWon(event, winners);
    log.info("행사의 받을 사람을 정했습니다: {} ({}명 가운데 {}명)", eventId, entries.size(), winners.size());
  }

  /** 여는 시각이 가까워졌다고 알림을 켠 학생에게 알린다 */
  void alarm(EntryEvent event) {
    if (eventRepository.markAlarmed(event.id())) {
      entryNotices.notifyOpening(event, eventRepository.findAlarmReceivers(event.id()));
    }
  }

  boolean cancel(UUID eventId, UUID memberId) {
    eventRepository.lock(eventId);
    return entryRepository.cancel(eventId, memberId);
  }

  // Redis가 옛 상태로 돌아간 순간에 받은 신청은 이미 쓴 번호와 겹칠 수 있다. 먼저 쓴 사람은 그대로 두고 맨 뒤 번호를 준다
  private void renumber(EntryEvent event, Collection<Applied> applied, List<UUID> missing, boolean ranked) {
    log.error("신청 번호가 겹쳐 뒤 번호로 옮깁니다: 행사 {}, {}건", event.id(), missing.size());
    Map<UUID, Applied> byMember = applied.stream().collect(Collectors.toMap(Applied::memberId, Function.identity(), (one, other) -> one));
    int last = entryRepository.findLastNumber(event.id());
    for (UUID memberId : missing) {
      entryRepository.save(event.id(), List.of(new Applied(memberId, ++last, byMember.get(memberId).appliedAt())), ranked, event.capacity());
    }
  }
}
