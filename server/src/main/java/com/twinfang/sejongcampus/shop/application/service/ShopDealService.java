package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse.Account;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopDealRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopDealRepository.Row;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 제휴 읽기. 누가 보는지에 따라 관리 정보를 뺀다 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class ShopDealService {

  private final ShopDealRepository dealRepository;
  private final OfficialAccountRepository accountRepository;
  private final FileService fileService;
  private final FileProperties fileProperties;

  public List<ShopDealResponse> getAll(UUID memberId) {
    return forStudents(dealRepository.findShown(memberId));
  }

  List<ShopDealResponse> getByShop(UUID shopId, UUID memberId) {
    return forStudents(dealRepository.findShownByShop(shopId, memberId));
  }

  /** 맡은 학생에게는 숨긴 제휴와 누가 올렸는지도 준다 */
  public List<ShopDealResponse> getByAccount(UUID accountId, UUID memberId) {
    if (accountRepository.findRole(accountId, memberId).isPresent()) {
      return complete(dealRepository.findByAccount(accountId, memberId)).stream().map(ShopDealResponse::forOperator).toList();
    }
    if (!accountRepository.isVisible(accountId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    return forStudents(dealRepository.findShownByAccount(accountId, memberId));
  }

  /** 관리자에게만 준다. shopId가 null이면 모든 제휴다 */
  List<ShopDealResponse> getForAdmin(UUID shopId) {
    return complete(dealRepository.findAll(shopId));
  }

  private List<ShopDealResponse> forStudents(List<Row> rows) {
    return complete(rows).stream().map(ShopDealResponse::forStudent).toList();
  }

  // 사진과 로고의 주소를 채운다
  private List<ShopDealResponse> complete(List<Row> rows) {
    Map<UUID, List<FileResponse>> photos = fileService.findByTargets(FilePurpose.SHOP_DEAL_IMAGE, rows.stream().map(row -> row.deal().id()).toList());
    return rows.stream().map(row -> {
      ShopDealResponse deal = row.deal();
      Account account = deal.account();
      return new ShopDealResponse(deal.id(), deal.name(), deal.shop(), deal.benefit(), deal.terms(), deal.endsOn(), deal.ended(), null,
          new Account(account.id(), account.name(), account.kind(), row.logoKey() == null ? null : fileProperties.publicUrl(row.logoKey())), deal.manage())
          .withPhoto(photos.containsKey(deal.id()) ? photos.get(deal.id()).getFirst() : null);
    }).toList();
  }
}
