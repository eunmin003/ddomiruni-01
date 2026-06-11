import 'dart:io';
import 'package:drift/drift.dart';
// 💡 아래의 native.dart 가 있어야 lazyDatabase 오류가 완전히 사라집니다!
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:calender_sheduler/model/schedule.dart';

part 'drift_database.g.dart';

@DriftDatabase(tables: [Schedules])
class LocalDatabase extends _$LocalDatabase {

  // 💡 앱 전체에서 단 하나의 데이터베이스 파일(선로)만 공유하도록 만드는 싱글톤 규칙
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // 1. 특정 날짜의 일정을 실시간으로 계속 감시하며 홈 화면으로 배달해주는 함수
  Stream<List<Schedule>> watchSchedules(DateTime date) {
    return (select(schedules)..where((tbl) => tbl.date.equals(date))).watch();
  }

  // 2. 입력창(BottomSheet)에서 넘겨받은 마감 일정을 디바이스에 영구 저장하는 함수
  Future<int> createSchedule(SchedulesCompanion data) =>
      into(schedules).insert(data);

  // 3. 리스트 카드를 밀어서 삭제했을 때 내부 데이터베이스 파일에서도 지워버리는 함수
  Future<int> removeSchedule(int id) =>
      (delete(schedules)..where((tbl) => tbl.id.equals(id))).go();

  // 4. 슬라이더 바를 조작했을 때 현재 완료 분량을 실시간으로 갱신해주는 핵심 함수
  Future<int> updateCurrentAmount(int id, int currentAmount) =>
      (update(schedules)..where((tbl) => tbl.id.equals(id)))
          .write(SchedulesCompanion(currentAmount: Value(currentAmount)));

} // 💡 LocalDatabase 클래스는 여기서 깔끔하게 닫혀야 합니다!

// 스마트폰 내부 안전한 문서 저장 폴더에 영구 보관용 sqlite 파일을 매칭하는 로직
QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'db.sqlite'));
    return NativeDatabase(file);
  });
}