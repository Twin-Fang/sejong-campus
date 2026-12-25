package com.twinfang.sejongcampus.showcase.application.service;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class ShowcaseImages {

  private final FileService fileService;

  public Map<UUID, FileResponse> find(List<Showcase> showcases) {
    return first(fileService.findByTargets(FilePurpose.SHOWCASE_IMAGE, showcases.stream().map(Showcase::getId).toList()));
  }

  public Map<UUID, FileResponse> findKept(List<Showcase> showcases) {
    return first(fileService.findKept(showcases.stream().map(Showcase::getId).toList()));
  }

  private Map<UUID, FileResponse> first(Map<UUID, List<FileResponse>> files) {
    return files.entrySet().stream().collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getFirst()));
  }

  public FileResponse find(Showcase showcase) {
    return find(List.of(showcase)).get(showcase.getId());
  }

  public void replace(Showcase showcase, UUID imageFileId) {
    fileService.replace(FilePurpose.SHOWCASE_IMAGE, showcase.getId(), showcase.getMemberId(), Stream.ofNullable(imageFileId).toList());
  }

  public void delete(Showcase showcase) {
    fileService.deleteAll(FilePurpose.SHOWCASE_IMAGE, showcase.getId(), true);
  }
}
