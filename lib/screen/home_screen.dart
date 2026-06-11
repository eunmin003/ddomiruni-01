import 'package:flutter/material.dart';
import 'package:calender_sheduler/component/today_banner.dart';
import 'package:calender_sheduler/component/schedule_bottom_sheet.dart';
import 'package:calender_sheduler/const/colors.dart';
import 'package:calender_sheduler/database/drift_database.dart';
import 'package:drift/drift.dart' hide Column;

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime selectedDate = DateTime.utc(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  late final LocalDatabase database;

  @override
  void initState() {
    super.initState();
    database = LocalDatabase();
  }

  // 시간 단위 정밀 압박도 단계 계산 함수 (0~4단계)
  int getAdvancedPressureLevel(DateTime deadlineDate, int endTime, int totalAmount, int currentAmount) {
    final now = DateTime.now();
    final targetDateTime = DateTime(deadlineDate.year, deadlineDate.month, deadlineDate.day, endTime, 0);

    if (targetDateTime.isBefore(now)) return 0;

    int remainingAmount = totalAmount - currentAmount;
    if (remainingAmount <= 0) return 0;

    int remainingHours = targetDateTime.difference(now).inHours;
    if (remainingHours <= 1) return 4;

    double amountPerHour = remainingAmount / remainingHours;

    if (amountPerHour >= 2.0) return 4;
    if (amountPerHour >= 1.0) return 3;   // 위기 (😱 상태 가동)
    if (amountPerHour >= 0.5) return 2;
    if (amountPerHour >= 0.2) return 1;
    return 0;
  }

  // 명세서 이미지에 매칭되는 부드러운 파스텔톤 카드 배경색 변경
  Color getHeatmapColor(int level) {
    switch (level) {
      case 4: return const Color(0xFFFFEBEE); // 멸망 (아주 연한 빨강)
      case 3: return const Color(0xFFFFF9C4); // 위기 (선명한 파스텔 옐로우 - 이미지 베이스)
      case 2: return const Color(0xFFFFFDE7); // 경고 (밝은 크림 옐로우)
      case 1: return const Color(0xFFF3E5F5); // 보통 (연보라)
      case 0:
      default:
        return const Color(0xFFE8F5E9); // 평온 (연초록)
    }
  }

  Map<String, dynamic> calculateAdvancedPressure(DateTime deadlineDate, int endTime, int totalAmount, int currentAmount) {
    final now = DateTime.now();
    final targetDateTime = DateTime(deadlineDate.year, deadlineDate.month, deadlineDate.day, endTime, 0);

    int remainingHours = targetDateTime.difference(now).inHours;
    if (remainingHours < 0) remainingHours = 0;

    double progressPercent = totalAmount > 0 ? (currentAmount / totalAmount) * 100 : 0;
    int level = getAdvancedPressureLevel(deadlineDate, endTime, totalAmount, currentAmount);

    return {
      'remainingHours': remainingHours,
      'progress': progressPercent.toStringAsFixed(0),
      'color': getHeatmapColor(level),
      'level': level,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: PRIMARY_COLOR,
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isDismissible: true,
            builder: (_) => ScheduleBottomSheet(selectedDate: selectedDate),
            isScrollControlled: true,
          );
        },
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: StreamBuilder<List<dynamic>>(
          stream: database.watchSchedules(selectedDate),
          builder: (context, snapshot) {
            final scheduleList = snapshot.data ?? [];
            final scheduleCount = scheduleList.length;

            return Column(
              children: [
                // 1. 달력 영역 상단 배치
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text("${selectedDate.year}년 ${selectedDate.month}월", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, crossAxisSpacing: 6, mainAxisSpacing: 6),
                        itemCount: 28,
                        itemBuilder: (context, index) {
                          final day = index + 1;
                          final targetDate = DateTime.utc(selectedDate.year, selectedDate.month, day);
                          final targetSchedules = scheduleList.where((s) => s.date.day == day).toList();

                          int totalAmt = 0; int totalCurAmt = 0; int targetEndTime = 18;
                          if (targetSchedules.isNotEmpty) {
                            totalAmt = targetSchedules.first.amount;
                            totalCurAmt = targetSchedules.first.currentAmount;
                            targetEndTime = targetSchedules.first.endTime;
                          }

                          final int level = getAdvancedPressureLevel(targetDate, targetEndTime, totalAmt, totalCurAmt);
                          final bool isSelected = selectedDate.day == day;

                          return GestureDetector(
                            onTap: () => setState(() => selectedDate = targetDate),
                            child: Container(
                              decoration: BoxDecoration(
                                color: getHeatmapColor(level),
                                borderRadius: BorderRadius.circular(6),
                                border: isSelected ? Border.all(color: PRIMARY_COLOR, width: 2.5) : null,
                              ),
                              child: Center(child: Text('$day', style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                TodayBanner(selectedDate: selectedDate, count: scheduleCount),
                const SizedBox(height: 8.0),

                // 2. 리스트 뷰 및 명세서 커스텀 카드 영역
                Expanded(
                  child: scheduleList.isEmpty
                      ? const Center(child: Text('이날은 잡힌 마감 일정이 없습니다.', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                    itemCount: scheduleCount,
                    itemBuilder: (context, index) {
                      final schedule = scheduleList[index];
                      final calc = calculateAdvancedPressure(schedule.date, schedule.endTime, schedule.amount, schedule.currentAmount);

                      return Dismissible(
                        key: ObjectKey(schedule.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 8.0, left: 8.0, right: 8.0),
                          decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.only(right: 20.0),
                          alignment: Alignment.centerRight,
                          child: const Icon(Icons.delete_forever, color: Colors.white, size: 30),
                        ),
                        onDismissed: (direction) async {
                          await database.removeSchedule(schedule.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 12.0),
                          child: Card(
                            color: calc['color'], // 🎨 매칭된 레벨별 연노랑/연빨강 파스텔 배경
                            elevation: 3,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 상단 텍스트 및 이모티콘 레이아웃 배열
                                  Row(
                                    children: [
                                      // 이미지 매칭: 위험 단계에 따른 압박 체감 대형 이모티콘 노출
                                      calc['level'] >= 3
                                          ? const Text("😱", style: TextStyle(fontSize: 45))
                                          : const Text("😐", style: TextStyle(fontSize: 45)),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${schedule.content} (남은 시간: ${calc['remainingHours']}시간)',
                                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '📊 현재 진도율: ${calc['progress']}% (${schedule.currentAmount} / ${schedule.amount} 단원 완료)',
                                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.blueAccent),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${schedule.startTime.toString().padLeft(2, '0')}시~${schedule.endTime.toString().padLeft(2, '0')}시',
                                        style: TextStyle(color: PRIMARY_COLOR, fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: schedule.currentAmount.toDouble(),
                                    min: 0,
                                    max: schedule.amount.toDouble(),
                                    divisions: schedule.amount > 0 ? schedule.amount : 1,

                                    // 💡 변수 대신 플러터 순정 보라색을 직접 강제로 먹여버립니다!
                                    activeColor: Colors.purple,         // 완전히 선명한 보라색 트랙
                                    inactiveColor: Colors.purple[100],  // 연한 보라색 배경 트랙
                                    thumbColor: Colors.purple,          // 동그란 보라색 손잡이

                                    onChanged: (double value) async {
                                      await database.updateCurrentAmount(schedule.id, value.toInt());
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  // 💡 [이미지 내부 스펙 완벽 대조] 알약 캡슐형 슬라이더 트랙 패널
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                        color: Colors.white, // 카드 안에 무조건 흰색 트랙바 박스로 고정 분리
                                        borderRadius: BorderRadius.circular(30), // 동글동글한 알약 형태 마감
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.04),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          )
                                        ]
                                    ),
                                    child: Row(
                                      children: [
                                        const Text(
                                          '🏃‍♂️ 진도 변경:',
                                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '0',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold),
                                        ),
                                        Expanded(
                                          child: SliderTheme(
                                            // 명세서 그림처럼 동그라미 손잡이를 묵직하고 깔끔하게 튜닝
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 5,
                                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0),
                                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                                            ),
                                            child: Slider(
                                              value: schedule.currentAmount.toDouble(),
                                              min: 0,
                                              max: schedule.amount.toDouble(),
                                              divisions: schedule.amount > 0 ? schedule.amount : 1,
                                              activeColor: PRIMARY_COLOR,         // 활성화 트랙 (진보라)
                                              inactiveColor: const Color(0xFFE1BEE7), // 안 밀린 트랙 (연보라)
                                              thumbColor: PRIMARY_COLOR,           // 메인 보라 손잡이
                                              onChanged: (double value) async {
                                                await database.updateCurrentAmount(schedule.id, value.toInt());
                                              },
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${schedule.amount}',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}