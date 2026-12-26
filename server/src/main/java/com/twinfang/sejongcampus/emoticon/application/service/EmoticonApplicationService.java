package com.twinfang.sejongcampus.emoticon.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonPackRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.MyEmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonPackRepository;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.ReceivedPackRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 만든 묶음을 신청하고 내리는 일 */
@Service
@RequiredArgsConstructor
@Transactional
public class EmoticonApplicationService {

  private static final int MAX_PER_MEMBER = 10;

  private final EmoticonPackRepository packRepository;
  private final ReceivedPackRepository receivedPackRepository;
  private final EmoticonImages emoticonImages;

  @Transactional(readOnly = true)
  public List<MyEmoticonPackResponse> getMine(UUID memberId) {
    List<EmoticonPack> packs = packRepository.findByMemberIdOrderByCreatedAtDescId(memberId);
    List<UUID> ids = packs.stream().map(EmoticonPack::getId).toList();
    Map<UUID, List<EmoticonResponse>> emoticons = emoticonImages.find(ids);
    Map<UUID, Integer> received = receivedPackRepository.count(ids);
    return packs.stream().map(pack -> MyEmoticonPackResponse.of(pack, received.getOrDefault(pack.getId(), 0),
        emoticons.getOrDefault(pack.getId(), List.of()))).toList();
  }

  public MyEmoticonPackResponse apply(UUID memberId, EmoticonPackRequest request) {
    if (packRepository.countByMemberIdAndStatusNot(memberId, EmoticonPackStatus.CLOSED) >= MAX_PER_MEMBER) {
      throw new CustomException(ErrorCode.TOO_MANY_EMOTICON_PACKS);
    }
    return saveImages(packRepository.save(EmoticonPack.applied(memberId, request.name().strip(), request.summary().strip(), request.maker().strip())), request);
  }

  /** 받은 학생이 있는 묶음이 확인 없이 바뀌지 않게, 공개한 뒤에는 고칠 수 없다 */
  public MyEmoticonPackResponse update(UUID memberId, UUID packId, EmoticonPackRequest request) {
    EmoticonPack pack = requireMine(memberId, packId);
    if (pack.isPublished()) {
      throw new CustomException(ErrorCode.EMOTICON_PACK_PUBLISHED);
    }
    pack.apply(request.name().strip(), request.summary().strip(), request.maker().strip());
    return saveImages(pack, request);
  }

  /** 공개한 적이 없으면 신청을 지우고, 공개했으면 새로 받을 수 없게 내린다 */
  public void takeDown(UUID memberId, UUID packId) {
    takeDown(requireMine(memberId, packId));
  }

  /** 탈퇴하는 회원의 묶음을 내리고 만든 사람의 이름을 지운다 */
  public void leave(UUID memberId) {
    packRepository.findByMemberIdOrderByCreatedAtDescId(memberId).forEach(pack -> {
      pack.clearMaker();
      takeDown(pack);
    });
    packRepository.flush();
  }

  private void takeDown(EmoticonPack pack) {
    if (pack.isPublished()) {
      pack.close();
      return;
    }
    emoticonImages.deleteAll(pack);
    packRepository.delete(pack);
  }

  private MyEmoticonPackResponse saveImages(EmoticonPack pack, EmoticonPackRequest request) {
    emoticonImages.replace(pack, pack.getMemberId(), request.emoticons());
    return MyEmoticonPackResponse.of(pack, 0, emoticonImages.find(pack.getId()));
  }

  private EmoticonPack requireMine(UUID memberId, UUID packId) {
    return packRepository.findByIdAndMemberId(packId, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
