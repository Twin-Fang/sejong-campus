package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.core.FileType;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
import com.twinfang.sejongcampus.file.infrastructure.storage.FileStorage;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.security.DigestInputStream;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Collection;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
@Transactional
public class FileService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int MAX_UPLOADS_PER_DAY = 50;
  // 묶음 하나에 그림이 24개라 다른 파일과 따로 센다
  private static final int MAX_EMOTICONS_PER_DAY = 150;
  private static final int MAX_NAME_LENGTH = 255;

  private final StoredFileRepository fileRepository;
  private final FileStorage fileStorage;
  private final FileValidator fileValidator;
  private final ImageMetadataCleaner imageMetadataCleaner;
  private final PurchaseCodeMarker purchaseCodeMarker;
  private final FileProperties fileProperties;

  /** 관리자가 올리면 ownerId가 null이고 하루에 올리는 수를 세지 않는다 */
  public FileResponse upload(UUID ownerId, FilePurpose purpose, MultipartFile upload) {
    if (ownerId != null && isOverLimit(ownerId, purpose)) {
      throw new CustomException(ErrorCode.TOO_MANY_UPLOADS);
    }
    return toResponse(save(ownerId, purpose, null, upload));
  }

  /** 관리자가 올려 바로 대상에 붙인다. 올린 회원은 없다 */
  public void saveByAdmin(FilePurpose purpose, UUID targetId, MultipartFile upload) {
    save(null, purpose, targetId, upload);
  }

  private StoredFile save(UUID ownerId, FilePurpose purpose, UUID targetId, MultipartFile upload) {
    String originalName = cleanName(upload.getOriginalFilename());
    try {
      Path temp = Files.createTempFile("upload-", null);
      try {
        Files.copy(upload.getInputStream(), temp, StandardCopyOption.REPLACE_EXISTING);
        FileType type = fileValidator.validate(purpose, originalName, temp);
        // 사진의 정보를 지우면 구매 코드도 사라져서 먼저 읽는다
        UUID examPurchaseId = purpose == FilePurpose.EXAM_MATERIAL ? purchaseCodeMarker.find(Files.readAllBytes(temp)).orElse(null) : null;
        imageMetadataCleaner.clean(type, temp);
        StoredFile file = new StoredFile(ownerId, purpose, newKey(purpose, type), originalName, type, Files.size(temp), sha256(temp));
        file.markPurchased(examPurchaseId);
        file.attach(targetId, 0);
        return store(file, temp);
      } finally {
        Files.deleteIfExists(temp);
      }
    } catch (IOException e) {
      throw new UncheckedIOException("파일을 저장하지 못했습니다", e);
    }
  }

  /** 대상이 쓰는 파일을 fileIds로 맞춘다. 목록에서 빠진 파일은 지운다 */
  public void replace(FilePurpose purpose, UUID targetId, UUID ownerId, List<UUID> fileIds) {
    if (fileIds.size() > purpose.getMaxCount()) {
      throw new CustomException(ErrorCode.TOO_MANY_FILES, "파일은 " + purpose.getMaxCount() + "개까지 붙일 수 있어요.");
    }
    Map<UUID, StoredFile> files = fileRepository.findAllForAttach(fileIds).stream()
        .filter(file -> file.getPurpose() == purpose)
        // 여러 사람이 함께 고치는 대상이면 이미 붙은 파일은 다른 사람이 올린 것일 수 있다
        .filter(file -> file.getTargetId() == null ? Objects.equals(ownerId, file.getOwnerId()) : file.getTargetId().equals(targetId))
        .collect(Collectors.toMap(StoredFile::getId, Function.identity()));
    if (files.size() != fileIds.size()) {
      throw new CustomException(ErrorCode.FILE_NOT_USABLE);
    }
    find(purpose, targetId).stream().filter(file -> !files.containsKey(file.getId())).forEach(StoredFile::delete);
    for (int i = 0; i < fileIds.size(); i++) {
      files.get(fileIds.get(i)).attach(targetId, i);
    }
  }

  /** 대상을 지울 때 붙어 있던 파일도 지운다. keep이면 관리자가 볼 수 있게 저장소에는 남긴다 */
  public void deleteAll(FilePurpose purpose, UUID targetId, boolean keep) {
    find(purpose, targetId).forEach(keep ? StoredFile::deleteAndKeep : StoredFile::delete);
  }

  @Transactional(readOnly = true)
  public Map<UUID, List<FileResponse>> findByTargets(FilePurpose purpose, Collection<UUID> targetIds) {
    return fileRepository.findByPurposeAndTargetIdInAndDeletedAtIsNullOrderBySortOrder(purpose, targetIds).stream()
        .collect(Collectors.groupingBy(StoredFile::getTargetId, Collectors.mapping(this::toResponse, Collectors.toList())));
  }

  /** 지운 글에 남긴 파일. 관리자에게만 준다 */
  @Transactional(readOnly = true)
  public Map<UUID, List<FileResponse>> findKept(Collection<UUID> targetIds) {
    return fileRepository.findByTargetIdInAndKeptIsTrueAndPurgedAtIsNullOrderBySortOrder(targetIds).stream()
        .collect(Collectors.groupingBy(StoredFile::getTargetId, Collectors.mapping(this::toResponse, Collectors.toList())));
  }

  @Transactional(readOnly = true)
  public StoredFile getKept(UUID id) {
    return fileRepository.findByIdAndKeptIsTrueAndPurgedAtIsNull(id).orElseThrow(this::notFound);
  }

  @Transactional(readOnly = true)
  public StoredFile getPublic(String storageKey) {
    return fileRepository.findByStorageKeyAndDeletedAtIsNull(storageKey)
        .filter(file -> file.getPurpose().isPublic())
        .orElseThrow(this::notFound);
  }

  @Transactional(readOnly = true)
  public StoredFile getMine(UUID id, UUID ownerId) {
    // 올린 스토리의 사진은 24시간이 지나면 본인도 받을 수 없어서 여기서 주지 않는다
    return fileRepository.findByIdAndOwnerIdAndDeletedAtIsNull(id, ownerId)
        .filter(file -> file.getPurpose() != FilePurpose.STORY_IMAGE || file.getTargetId() == null)
        .orElseThrow(this::notFound);
  }

  /** 대상에 붙어 있는 파일. 대상을 볼 수 있는지는 부르는 쪽이 확인한다 */
  @Transactional(readOnly = true)
  public StoredFile getAttached(FilePurpose purpose, UUID targetId, UUID id) {
    return find(purpose, targetId).stream().filter(file -> file.getId().equals(id)).findFirst().orElseThrow(this::notFound);
  }

  @Transactional(readOnly = true)
  public StoredFile getProfilePhoto(UUID id) {
    return fileRepository.findByIdAndPurposeAndTargetIdIsNotNullAndDeletedAtIsNull(id, FilePurpose.PROFILE_PHOTO).orElseThrow(this::notFound);
  }

  /** 문제가 나왔는지는 부르는 쪽이 확인한다 */
  @Transactional(readOnly = true)
  public StoredFile getQuizImage(UUID id) {
    return fileRepository.findByIdAndPurposeAndTargetIdIsNotNullAndDeletedAtIsNull(id, FilePurpose.QUIZ_IMAGE).orElseThrow(this::notFound);
  }

  /** 아직 쓰지 않은 파일만 바로 지운다. 붙인 파일은 붙인 글에서 뺀다 */
  public void deleteUnused(UUID id, UUID ownerId) {
    StoredFile file = fileRepository.findAllForAttach(List.of(id)).stream()
        .filter(found -> ownerId.equals(found.getOwnerId()))
        .findFirst().orElseThrow(this::notFound);
    if (file.getTargetId() != null) {
      throw new CustomException(ErrorCode.FILE_IN_USE);
    }
    file.delete();
  }

  public Resource load(StoredFile file) {
    Resource resource = fileStorage.load(file.getStorageKey());
    if (!resource.exists()) {
      throw new IllegalStateException("저장소에 파일이 없습니다: " + file.getStorageKey());
    }
    return resource;
  }

  private boolean isOverLimit(UUID ownerId, FilePurpose purpose) {
    Instant after = Instant.now().minus(Duration.ofDays(1));
    return purpose == FilePurpose.EMOTICON_IMAGE
        ? fileRepository.countByOwnerIdAndPurposeAndCreatedAtAfter(ownerId, purpose, after) >= MAX_EMOTICONS_PER_DAY
        : fileRepository.countByOwnerIdAndPurposeNotAndCreatedAtAfter(ownerId, FilePurpose.EMOTICON_IMAGE, after) >= MAX_UPLOADS_PER_DAY;
  }

  private List<StoredFile> find(FilePurpose purpose, UUID targetId) {
    return fileRepository.findByPurposeAndTargetIdInAndDeletedAtIsNullOrderBySortOrder(purpose, List.of(targetId));
  }

  // 기록을 먼저 넣어 보고 파일을 저장한다. 파일 저장이 실패하면 기록도 되돌아간다
  private StoredFile store(StoredFile file, Path temp) throws IOException {
    StoredFile saved = fileRepository.saveAndFlush(file);
    fileStorage.save(saved.getStorageKey(), temp);
    return saved;
  }

  private String sha256(Path file) throws IOException {
    MessageDigest digest = sha256();
    try (InputStream input = new DigestInputStream(Files.newInputStream(file), digest)) {
      input.transferTo(OutputStream.nullOutputStream());
    }
    return HexFormat.of().formatHex(digest.digest());
  }

  private MessageDigest sha256() {
    try {
      return MessageDigest.getInstance("SHA-256");
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }

  private String newKey(FilePurpose purpose, FileType type) {
    LocalDate today = LocalDate.now(SEOUL);
    return "%s/%s/%d/%02d/%s.%s".formatted(purpose.isPublic() ? "public" : "private", purpose.getFolder(),
        today.getYear(), today.getMonthValue(), UUID.randomUUID(), type.extension());
  }

  // 일부 브라우저는 경로까지 보낸다. 화면과 응답 헤더에 쓰이므로 제어 문자를 뺀다
  private String cleanName(String name) {
    String fileName = name == null ? "" : StringUtils.getFilename(name.replace('\\', '/')).replaceAll("\\p{Cntrl}", "").strip();
    if (fileName.length() > MAX_NAME_LENGTH) {
      throw new CustomException(ErrorCode.FILE_NAME_TOO_LONG);
    }
    return fileName;
  }

  private FileResponse toResponse(StoredFile file) {
    return new FileResponse(file.getId(), file.getOriginalName(), file.getFileType(), file.getFileType().getContentType(), file.getSizeBytes(), url(file));
  }

  private String url(StoredFile file) {
    if (file.isKept()) {
      return "/api/admin/files/" + file.getId() + "/content";
    }
    return file.getPurpose().isPublic() ? fileProperties.publicUrl(file.getStorageKey()) : null;
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
