/// 한 강의(과목과 교수)의 강의평 주소. 웹의 /reviews/{과목}/{교수}와 같다.
String courseReviewsLocation(String courseNumber, String instructor) =>
    '/reviews/${Uri.encodeComponent(courseNumber)}/${Uri.encodeComponent(instructor)}';
