import 'package:drift/drift.dart';

class Schedules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get content => text()();
  IntColumn get amount => integer()();       // 총 목표 분량 (예: 100페이지)
  IntColumn get currentAmount => integer().withDefault(const Constant(0))(); // 💡 추가: 현재 완료 분량
  DateTimeColumn get date => dateTime()();
  IntColumn get startTime => integer()();
  IntColumn get endTime => integer()();
}