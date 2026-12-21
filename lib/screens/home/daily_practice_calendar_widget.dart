import 'package:flutter/material.dart';
import '../../services/daily_practice_service.dart';
import '../../theme/app_theme.dart';

class DailyPracticeCalendarWidget extends StatefulWidget {
  const DailyPracticeCalendarWidget({super.key});

  @override
  State<DailyPracticeCalendarWidget> createState() =>
      _DailyPracticeCalendarWidgetState();
}

class _DailyPracticeCalendarWidgetState
    extends State<DailyPracticeCalendarWidget> {
  static const Color _activeGreen = Color(0xFF16A34A);
  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int delta) {
    final now = DateTime.now();
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    final currentMonth = DateTime(now.year, now.month, 1);
    if (next.isAfter(currentMonth)) return;
    setState(() {
      _visibleMonth = next;
    });
    DailyPracticeService.instance.fetchMonthActivity(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText =
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final defaultCellBg = isDark ? AppTheme.inputFillDark : AppTheme.inputFill;

    final now = DateTime.now();
    final isCurrentMonth =
        _visibleMonth.year == now.year && _visibleMonth.month == now.month;

    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday; // 1=Mon..7=Sun
    final leadingEmpty = firstWeekday - 1;

    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return ListenableBuilder(
      listenable: DailyPracticeService.instance,
      builder: (context, _) {
        final service = DailyPracticeService.instance;
        final selectedSummary = _selectedDate != null
            ? service.activityForDate(_selectedDate!)
            : null;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Month Header + Navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.chevron_left_rounded, color: primaryText),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _changeMonth(-1),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          color: isCurrentMonth ? secondaryText.withValues(alpha: 0.35) : primaryText,
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: isCurrentMonth ? null : () => _changeMonth(1),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Weekday Labels
              Row(
                children: weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: secondaryText,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),

              // Two-State Calendar Grid (GREEN vs DEFAULT)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: GridView.builder(
                  key: ValueKey<String>(
                    '${_visibleMonth.year}-${_visibleMonth.month}',
                  ),
                  shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingEmpty + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (context, index) {
                  if (index < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final day = index - leadingEmpty + 1;
                  final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
                  final isActive = service.isDateActive(date);
                  final isSelected = _selectedDate != null &&
                      _selectedDate!.year == date.year &&
                      _selectedDate!.month == date.month &&
                      _selectedDate!.day == date.day;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedDate = date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isActive ? _activeGreen : defaultCellBg,
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected
                            ? Border.all(color: primaryText, width: 1.8)
                            : null,
                      ),
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isActive ? Colors.white : primaryText,
                        ),
                      ),
                    ),
                  );
                },
              ),
              ),
              const SizedBox(height: 12),

              // Legend (ONLY TWO STATES)
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _activeGreen,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Attempted',
                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: defaultCellBg,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: borderCol),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'No attempt',
                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                  ),
                ],
              ),

              if (_selectedDate != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: defaultCellBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Activity on ${DailyPracticeService.formatLocalDate(_selectedDate!)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (selectedSummary == null ||
                          selectedSummary.totalAttempts == 0)
                        Text(
                          'No questions attempted on this date.',
                          style: TextStyle(fontSize: 12, color: secondaryText),
                        )
                      else ...[
                        Text(
                          'Subjects practised: ${selectedSummary.subjectsPractised.join(', ')}',
                          style: TextStyle(fontSize: 12, color: primaryText),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Attempted: ${selectedSummary.totalAttempts} · Correct: ${selectedSummary.correctAttempts} · Incorrect: ${selectedSummary.incorrectAttempts}',
                          style: TextStyle(fontSize: 12, color: secondaryText),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

