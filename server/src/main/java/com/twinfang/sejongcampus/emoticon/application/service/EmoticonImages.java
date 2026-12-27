package com.twinfang.sejongcampus.emoticon.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonItem;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonResponse;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.Emoticon;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonRepository;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 묶음에 든 그림을 읽고 바꾼다 */
@Component
@RequiredArgsConstructor
class EmoticonImages {

  private final EmoticonRepository emoticonRepository;
  private final FileService fileService;

  Map<UUID, List<EmoticonResponse>> find(Collection<UUID> packIds) {
    return toResponses(emoticonRepository.findByPackIdInAndRemovedAtIsNullOrderBySortOrder(packIds));
  }

  List<EmoticonResponse> find(UUID packId) {
    return find(List.of(packId)).getOrDefault(packId, List.of());
  }

  Map<UUID, String> findCovers(Collection<UUID> packIds) {
    return toResponses(emoticonRepository.findByPackIdInAndRemovedAtIsNullAndSortOrder(packIds, 0)).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getFirst().url()));
  }

  Map<UUID, String> findUrls(Collection<UUID> emoticonIds) {
    return fileService.findByTargets(FilePurpose.EMOTICON_IMAGE, emoticonIds).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getFirst().url()));
  }

  /** 묶음의 그림을 items로 맞춘다. 공개한 적이 있는 묶음에서 뺀 그림은 이미 보낸 메시지에 보이게 남긴다. ownerId는 그림을 올린 사람이고 관리자면 null이다 */
  void replace(EmoticonPack pack, UUID ownerId, List<EmoticonItem> items) {
    Map<UUID, Emoticon> current = emoticonRepository.findByPackIdInAndRemovedAtIsNullOrderBySortOrder(List.of(pack.getId())).stream()
        .collect(Collectors.toMap(Emoticon::getId, Function.identity()));
    for (int i = 0; i < items.size(); i++) {
      EmoticonItem item = items.get(i);
      if (item.id() == null) {
        Emoticon added = emoticonRepository.save(new Emoticon(pack.getId(), item.name().strip(), i));
        fileService.replace(FilePurpose.EMOTICON_IMAGE, added.getId(), ownerId, List.of(item.fileId()));
        continue;
      }
      Emoticon kept = current.remove(item.id());
      if (kept == null) {
        throw new CustomException(ErrorCode.EMOTICON_PACK_CHANGED);
      }
      kept.change(item.name().strip(), i);
    }
    current.values().forEach(emoticon -> remove(pack, emoticon));
  }

  /** 공개한 적이 없는 묶음의 그림을 모두 지운다 */
  void deleteAll(EmoticonPack pack) {
    emoticonRepository.findByPackIdInAndRemovedAtIsNullOrderBySortOrder(List.of(pack.getId())).forEach(emoticon -> remove(pack, emoticon));
  }

  private void remove(EmoticonPack pack, Emoticon emoticon) {
    if (pack.isPublished()) {
      emoticon.remove();
      return;
    }
    fileService.deleteAll(FilePurpose.EMOTICON_IMAGE, emoticon.getId(), false);
    emoticonRepository.delete(emoticon);
  }

  private Map<UUID, List<EmoticonResponse>> toResponses(List<Emoticon> emoticons) {
    Map<UUID, String> urls = findUrls(emoticons.stream().map(Emoticon::getId).toList());
    return emoticons.stream().collect(Collectors.groupingBy(Emoticon::getPackId, Collectors.mapping(
        emoticon -> new EmoticonResponse(emoticon.getId(), emoticon.getName(), urls.get(emoticon.getId())), Collectors.toList())));
  }
}
