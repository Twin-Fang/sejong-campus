import '../../domain/entities/campus_facility.dart';

CampusFacility campusFacilityFromJson(Map<String, dynamic> json) => CampusFacility(
  name: json['name'] as String,
  category: json['category'] as String,
  building: json['building'] as String,
  floor: json['floor'] as String,
  phone: json['phone'] as String?,
);
