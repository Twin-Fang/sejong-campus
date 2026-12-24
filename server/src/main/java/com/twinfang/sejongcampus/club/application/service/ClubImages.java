package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class ClubImages {

  private final FileService fileService;

  public Map<UUID, FileResponse> find(FilePurpose purpose, List<UUID> targetIds) {
    return fileService.findByTargets(purpose, targetIds).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getFirst()));
  }

  // 앞선 운영진이 올린 사진은 내 파일이 아니라서, 그대로 두는 사진은 다시 붙이지 않는다
  public void replace(FilePurpose purpose, UUID targetId, UUID memberId, UUID fileId) {
    FileResponse current = find(purpose, List.of(targetId)).get(targetId);
    if (current == null ? fileId != null : !current.id().equals(fileId)) {
      fileService.replace(purpose, targetId, memberId, Stream.ofNullable(fileId).toList());
    }
  }

  public void delete(FilePurpose purpose, UUID targetId) {
    fileService.deleteAll(purpose, targetId);
  }
}
