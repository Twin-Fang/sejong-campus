import '../../domain/entities/classroom.dart';

Classroom classroomFromJson(Map<String, dynamic> json) => Classroom(
  id: json['id'] as String,
  building: json['building'] as String,
  room: json['room'] as String,
  capacity: json['capacity'] as int,
  autoConfirmed: json['autoConfirmed'] as bool,
  remark: json['remark'] as String?,
);

Reservation reservationFromJson(Map<String, dynamic> json) => Reservation(
  number: json['number'] as String,
  confirmed: json['confirmed'] as bool,
  building: json['building'] as String,
  room: json['room'] as String,
  slot: (
    date: DateTime.parse(json['date'] as String),
    // 서버는 18:00:00 꼴로 준다
    start: (json['start'] as String).substring(0, 5),
    end: (json['end'] as String).substring(0, 5),
    people: json['people'] as int,
  ),
  form: (
    purpose: json['purpose'] as String,
    organization: json['organization'] as String,
    professor: json['professor'] as String,
    phone: json['phone'] as String,
  ),
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  department: json['department'] as String,
);

Map<String, dynamic> slotToJson(ClassroomSlot slot) => {
  'date': slot.date.toIso8601String().substring(0, 10),
  'start': slot.start,
  'end': slot.end,
  'people': slot.people,
};

Map<String, dynamic> applicationToJson(Classroom room, ClassroomSlot slot, ReservationForm form) => {
  'classroomId': room.id,
  ...slotToJson(slot),
  'purpose': form.purpose,
  'organization': form.organization,
  'professor': form.professor,
  'phone': form.phone,
  'noticeRead': true,
};
