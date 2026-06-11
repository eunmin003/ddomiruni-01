import 'package:flutter/material.dart';
import 'package:calender_sheduler/const/colors.dart';
import 'package:calender_sheduler/database/drift_database.dart';
import 'package:drift/drift.dart' hide Column;

class ScheduleBottomSheet extends StatefulWidget {
  final DateTime selectedDate;

  const ScheduleBottomSheet({
    Key? key,
    required this.selectedDate,
  }) : super(key: key);

  @override
  State<ScheduleBottomSheet> createState() => _ScheduleBottomSheetState();
}

class _ScheduleBottomSheetState extends State<ScheduleBottomSheet> {
  final GlobalKey<FormState> formKey = GlobalKey();

  int startTime = 9;
  int endTime = 18;
  String? content;
  int totalAmount = 10; // 기본 총 분량 설정

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        child: Container(
          color: Colors.white,
          height: MediaQuery.of(context).size.height / 2 + bottomInset,
          child: Padding(
            padding: EdgeInsets.only(left: 16.0, right: 16.0, bottom: bottomInset),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16.0),
                  const Text(
                    '새로운 마감 일정 등록',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16.0),
                  // 1. 과목 이름 입력창
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: '시험 과목 또는 일정 이름',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return '내용을 입력해 주세요.';
                      return null;
                    },
                    onSaved: (val) => content = val,
                  ),
                  const SizedBox(height: 16.0),
                  // 2. 총 목표 분량 입력창
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: '총 목표 분량 (단원/페이지 수)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    initialValue: '10',
                    validator: (val) {
                      if (val == null || val.isEmpty) return '목표 분량을 입력해 주세요.';
                      if (int.tryParse(val) == null) return '숫자만 입력 가능합니다.';
                      return null;
                    },
                    onSaved: (val) => totalAmount = int.parse(val!),
                  ),
                  const SizedBox(height: 16.0),
                  // 3. 등록 버튼
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onSavePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PRIMARY_COLOR,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('등록하기'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 💡 [핵심 교정] 입력받은 데이터를 새로 만든 진짜 로컬 DB 테이블 칸에 꽂아 넣는 로직
  void onSavePressed() async {
    if (formKey.currentState!.validate()) {
      formKey.currentState!.save();

      try {
        // 전역 혹은 상위 화면에 열려있는 진짜 로컬 데이터베이스 가져오기
        final database = LocalDatabase();

        // 💡 중요: 생성할 때 currentAmount를 0으로 명확하게 초기화해서 새 방에 집어넣습니다!
        await database.createSchedule(
          SchedulesCompanion(
            content: Value(content!),
            amount: Value(totalAmount),
            currentAmount: const Value(0), // 👈 처음 등록할 땐 완료 분량 0단원부터 시작!
            date: Value(widget.selectedDate),
            startTime: Value(startTime),
            endTime: Value(endTime),
          ),
        );

        if (mounted) {
          Navigator.of(context).pop(); // 정상 등록되면 입력창 닫기
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('데이터베이스 저장 실패: $e')),
        );
      }
    }
  }
}