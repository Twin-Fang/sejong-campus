package com.twinfang.sejongcampus.campus.application.controller;

import com.twinfang.sejongcampus.campus.application.dto.response.CampusBuildingResponse;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusEventResponse;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusScheduleResponse;
import com.twinfang.sejongcampus.campus.application.service.CampusScheduleService;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusFacilityResponse;
import com.twinfang.sejongcampus.campus.application.service.CampusFacilityService;
import com.twinfang.sejongcampus.campus.application.service.CampusService;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/campus")
@RequiredArgsConstructor
public class CampusController {

  private final CampusService campusService;
  private final CampusFacilityService campusFacilityService;
  private final CampusScheduleService campusScheduleService;

  @GetMapping("/events")
  public List<CampusEventResponse> getEvents() {
    return campusService.getEvents();
  }

  @GetMapping("/schedules")
  public List<CampusScheduleResponse> getSchedules() {
    return campusScheduleService.getSchedules();
  }

  @GetMapping("/buildings")
  public List<CampusBuildingResponse> getBuildings() {
    return campusService.getBuildings();
  }

  @GetMapping("/buildings/{name}/notices")
  public List<NoticeSummaryResponse> getBuildingNotices(@PathVariable String name) {
    return campusService.getBuildingNotices(name);
  }

  @GetMapping("/facilities")
  public List<CampusFacilityResponse> getFacilities() {
    return campusFacilityService.getFacilities();
  }
}
