package com.twinfang.sejongcampus.emoticon.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonPackSummaryResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackSort;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.Emoticon;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonPackRepository;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonRepository;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.ReceivedPackRepository;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 이모티콘을 둘러보고 받고 쓰는 일 */
@Service
@RequiredArgsConstructor
@Transactional
public class EmoticonService {

  private static final List<EmoticonPackStatus> RECEIVABLE = EmoticonPackStatus.where(EmoticonPackStatus::isReceivable);

  private final EmoticonPackRepository packRepository;
  private final EmoticonRepository emoticonRepository;
  private final ReceivedPackRepository receivedPackRepository;
  private final EmoticonImages emoticonImages;

  @Transactional(readOnly = true)
  public Page<EmoticonPackSummaryResponse> getPacks(UUID memberId, EmoticonPackSort sort, int page, int size) {
    PageRequest pageable = PageRequest.of(page, size);
    Page<EmoticonPack> packs = sort == EmoticonPackSort.NEW ? packRepository.findByStatusInOrderByPublishedAtDescId(RECEIVABLE, pageable)
        : packRepository.findPopular(RECEIVABLE.stream().map(EmoticonPackStatus::name).toList(), pageable);
    Map<UUID, String> covers = emoticonImages.findCovers(packs.map(EmoticonPack::getId).toList());
    Set<UUID> received = new HashSet<>(receivedPackRepository.findPackIds(memberId));
    return packs.map(pack -> new EmoticonPackSummaryResponse(pack.getId(), pack.getName(), pack.getMaker(), covers.get(pack.getId()),
        pack.isDefaultPack(), received.contains(pack.getId())));
  }

  /** 공개하기 전이거나 막은 묶음은 없는 것으로, 내린 묶음은 받은 학생에게만 준다 */
  @Transactional(readOnly = true)
  public EmoticonPackResponse getPack(UUID memberId, UUID packId) {
    EmoticonPack pack = requireShown(packId);
    boolean received = receivedPackRepository.findPackIds(memberId).contains(packId);
    if (!pack.getStatus().isReceivable() && !received) {
      throw new CustomException(ErrorCode.EMOTICON_PACK_CLOSED);
    }
    return toResponse(pack, received, emoticonImages.find(packId));
  }

  /** 채팅에서 쓸 수 있는 묶음. 기본 묶음 다음에 내가 정한 순서대로 준다 */
  @Transactional(readOnly = true)
  public List<EmoticonPackResponse> getUsable(UUID memberId) {
    List<UUID> receivedIds = receivedPackRepository.findPackIds(memberId);
    Map<UUID, EmoticonPack> received = packRepository.findAllById(receivedIds).stream()
        .filter(pack -> pack.getStatus().isUsable()).collect(Collectors.toMap(EmoticonPack::getId, Function.identity()));
    List<EmoticonPack> defaults = packRepository.findByDefaultPackIsTrueAndStatusInOrderByCreatedAt(RECEIVABLE);
    List<EmoticonPack> packs = Stream.concat(defaults.stream(), receivedIds.stream().filter(received::containsKey).map(received::get)).distinct().toList();
    Map<UUID, List<EmoticonResponse>> emoticons = emoticonImages.find(packs.stream().map(EmoticonPack::getId).toList());
    return packs.stream().map(pack -> toResponse(pack, received.containsKey(pack.getId()), emoticons.getOrDefault(pack.getId(), List.of()))).toList();
  }

  public void receive(UUID memberId, UUID packId) {
    if (!requireShown(packId).getStatus().isReceivable()) {
      throw new CustomException(ErrorCode.EMOTICON_PACK_CLOSED);
    }
    receivedPackRepository.add(memberId, packId);
  }

  public void remove(UUID memberId, UUID packId) {
    receivedPackRepository.remove(memberId, packId);
  }

  public void reorder(UUID memberId, List<UUID> packIds) {
    for (int i = 0; i < packIds.size(); i++) {
      receivedPackRepository.move(memberId, packIds.get(i), i);
    }
  }

  /** 기본 묶음이거나 받은 묶음의 그림만 보낼 수 있다 */
  @Transactional(readOnly = true)
  public void requireSendable(UUID memberId, UUID emoticonId) {
    emoticonRepository.findById(emoticonId)
        .filter(emoticon -> emoticon.getRemovedAt() == null)
        .flatMap(emoticon -> packRepository.findById(emoticon.getPackId()))
        .filter(pack -> pack.isDefaultPack() && pack.getStatus().isReceivable()
            || pack.getStatus().isUsable() && receivedPackRepository.findPackIds(memberId).contains(pack.getId()))
        .orElseThrow(() -> new CustomException(ErrorCode.EMOTICON_UNAVAILABLE));
  }

  /** 메시지에 있는 이모티콘. 막은 묶음의 그림은 관리자에게만 준다 */
  @Transactional(readOnly = true)
  public Map<UUID, SentEmoticonResponse> findSent(Collection<UUID> emoticonIds, boolean forAdmin) {
    if (emoticonIds.isEmpty()) {
      return Map.of();
    }
    List<Emoticon> emoticons = emoticonRepository.findAllById(emoticonIds);
    Set<UUID> shown = packRepository.findAllById(emoticons.stream().map(Emoticon::getPackId).distinct().toList()).stream()
        .filter(pack -> forAdmin || pack.getStatus().isShown()).map(EmoticonPack::getId).collect(Collectors.toSet());
    Map<UUID, String> urls = emoticonImages.findUrls(emoticonIds);
    return emoticons.stream().collect(Collectors.toMap(Emoticon::getId, emoticon -> !shown.contains(emoticon.getPackId())
        ? SentEmoticonResponse.ofId(emoticon.getId())
        : new SentEmoticonResponse(emoticon.getId(), emoticon.getPackId(), emoticon.getName(), urls.get(emoticon.getId()))));
  }

  private EmoticonPack requireShown(UUID packId) {
    return packRepository.findById(packId).filter(pack -> pack.getStatus().isShown())
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private EmoticonPackResponse toResponse(EmoticonPack pack, boolean received, List<EmoticonResponse> emoticons) {
    return new EmoticonPackResponse(pack.getId(), pack.getName(), pack.getSummary(), pack.getMaker(), pack.isDefaultPack(), received,
        pack.getStatus().isReceivable(), emoticons);
  }
}
