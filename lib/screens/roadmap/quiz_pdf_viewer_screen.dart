import 'package:flutter/material.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';

class QuizPdfViewerScreen extends StatelessWidget {
  final QuizPdfReport report;

  const QuizPdfViewerScreen({
    super.key,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE4E4E7),
      appBar: AppBar(
        title: Text('${report.subjectName} · Quiz PDF'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // PDF Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'CUTEBUDDIE QUIZ REPORT (PDF)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: Color(0xFF52525B),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111111),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'PDF',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  report.subjectName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111111),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Domain: ${report.category} · Level: ${report.level}',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF52525B)),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F4F5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE4E4E7)),
                  ),
                  child: Text(
                    'Score: ${report.scorePercentage}% (${report.earnedPoints}/${report.totalPoints} pts) · Completed: ${report.completedAt.toLocal().toString().split('.').first}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111111),
                    ),
                  ),
                ),
                const Divider(height: 28),
                if (report.items.isEmpty)
                  const Text(
                    'Quiz summary recorded. Retake or complete a quiz to include full question-by-question answers in this PDF.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF52525B)),
                  )
                else
                  ...List.generate(report.items.length, (i) {
                    final item = report.items[i];
                    const labels = ['A', 'B', 'C', 'D'];
                    final selText = item.selectedOptionIndex != null &&
                            item.selectedOptionIndex! < item.options.length
                        ? '${item.selectedOptionIndex! < labels.length ? labels[item.selectedOptionIndex!] : ''} - ${item.options[item.selectedOptionIndex!]}'
                        : 'Not answered';
                    final corrText = item.correctOptionIndex < item.options.length
                        ? '${item.correctOptionIndex < labels.length ? labels[item.correctOptionIndex] : ''} - ${item.options[item.correctOptionIndex]}'
                        : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${i + 1}. ${item.question}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111111),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...List.generate(item.options.length, (optIdx) {
                            final lbl = optIdx < labels.length
                                ? labels[optIdx]
                                : '${optIdx + 1}';
                            return Padding(
                              padding: const EdgeInsets.only(left: 10, bottom: 2),
                              child: Text(
                                '$lbl) ${item.options[optIdx]}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF3F3F46),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 4),
                          Text(
                            'Your Answer: $selText',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: item.isCorrect
                                  ? const Color(0xFF15803D)
                                  : Colors.redAccent,
                            ),
                          ),
                          Text(
                            'Correct Answer: $corrText',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111111),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

