import 'dart:typed_data';

enum ExamKind {
  original('ORIGINAL', '기출 원본'),
  restored('RESTORED', '기출 복원'),
  summary('SUMMARY', '정리본');

  const ExamKind(this.code, this.label);

  final String code;
  final String label;
}

/// 목록에서 볼 자료. [empty]는 그 목록이 비었을 때의 안내다.
enum ExamView {
  onSale('ON_SALE', '모든 자료', '자료를 올리면 여기에서 다른 학생이 살 수 있어요.'),
  purchased('PURCHASED', '내가 산 자료', '산 자료는 여기에 모여요. 몇 번이든 다시 받을 수 있어요.'),
  mine('MINE', '내가 올린 자료', '올린 자료와 팔린 수를 여기에서 볼 수 있어요.');

  const ExamView(this.code, this.label, this.empty);

  final String code;
  final String label;
  final String empty;
}

/// 목록의 자료 하나. 삭제 요청 화면의 찾기 결과에는 팔린 수 같은 값이 없어 0과 false다.
class Exam {
  const Exam({
    required this.id,
    required this.kind,
    required this.courseName,
    required this.instructor,
    required this.termName,
    this.likeCount = 0,
    this.dislikeCount = 0,
    this.salesCount = 0,
    this.onSale = true,
    this.hidden = false,
  });

  final String id;
  final ExamKind kind;
  final String courseName;
  final String instructor;
  final String termName;
  final int likeCount;
  final int dislikeCount;
  final int salesCount;
  final bool onSale;
  final bool hidden;
}

/// [total]은 모든 쪽의 자료 수다.
typedef ExamPageResult = ({List<Exam> rows, int total, int pages});

/// 산 자료의 평가. 하나를 누르면 서버가 다른 하나를 푼다.
enum ExamRating { like, dislike }

class ExamFile {
  const ExamFile({required this.id, required this.name, required this.contentType, required this.sizeBytes});

  final String id;
  final String name;
  final String contentType;
  final int sizeBytes;

  bool get isImage => contentType.startsWith('image/');
}

/// 사기 전에는 [files]가 비어 있고 [fileCount]만 온다.
class ExamDetail {
  const ExamDetail({
    required this.exam,
    required this.description,
    required this.mine,
    required this.owned,
    required this.liked,
    required this.disliked,
    required this.hasPreview,
    required this.price,
    required this.fileCount,
    required this.files,
  });

  final Exam exam;
  final String description;
  final bool mine;
  final bool owned;
  final bool liked;
  final bool disliked;
  final bool hasPreview;
  final int price;
  final int fileCount;
  final List<ExamFile> files;

  bool get readable => mine || owned;
}

typedef ExamCourse = ({String courseNumber, String name, String termName});

/// 올릴 수 있는 들은 과목. 학교에서 성적과 시간표를 받지 않았으면 [received]가 false다.
typedef ExamCourses = ({bool received, List<ExamCourse> courses});

typedef ExamDraft = ({ExamKind kind, String courseNumber, String instructor, String description, List<String> fileIds});

typedef PickedExamFile = ({String name, Uint8List bytes});
