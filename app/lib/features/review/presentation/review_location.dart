/// 한 강의(과목과 교수)의 강의평 주소. 웹의 /reviews/{과목}/{교수}와 같다.
String courseReviewsLocation(String courseNumber, String instructor) =>
    '/reviews/${Uri.encodeComponent(courseNumber)}/${Uri.encodeComponent(instructor)}';

/// 들은 과목 하나의 강의평 쓰기. 과목을 고르는 화면을 건너뛴다.
String reviewWriteLocation(String courseNumber) => '/reviews/write?course=${Uri.encodeQueryComponent(courseNumber)}';
