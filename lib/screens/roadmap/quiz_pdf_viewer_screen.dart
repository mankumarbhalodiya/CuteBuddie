import 'package:flutter/material.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';

class QuizPdfViewerScreen extends StatefulWidget {
  final QuizPdfReport report;

  const QuizPdfViewerScreen({
    super.key,
    required this.report,
  });

  @override
  State<QuizPdfViewerScreen> createState() => _QuizPdfViewerScreenState();
}

class _QuizPdfViewerScreenState extends State<QuizPdfViewerScreen> {
  bool _saving = false;

  Future<void> _savePdf() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final path = await QuizReportService.instance.exportPdfToFile(widget.report);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved: $path'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return Scaffold(
      backgroundColor: const Color(0xFFE4E4E7),
      appBar: AppBar(
        title: Text('${report.subjectName} · Quiz PDF'),
        actions: [
          IconButton(
            tooltip: 'Save PDF File',
            icon: const Icon(Icons.download_rounded),
            onPressed: _saving ? null : _savePdf,
          ),
        ],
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
                    final selText = item.selectedOptionIndex != null &&
                            item.selectedOptionIndex! < item.options.length
                        ? item.options[item.selectedOptionIndex!]
                        : 'Not answered';
                    final corrText = item.correctOptionIndex < item.options.length
                        ? item.options[item.correctOptionIndex]
                        : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q${i + 1}. ${item.question}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111111),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your Answer: $selText (${item.isCorrect ? "Correct" : "Incorrect"})',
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
                              color: Color(0xFF111111),
                            ),
                          ),
                          if (item.explanation.isNotEmpty)
                            Text(
                              'Explanation: ${item.explanation}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF52525B),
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton.icon(
            onPressed: _saving ? null : _savePdf,
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
            label: Text(_saving ? 'Generating PDF...' : 'Save PDF File'),
          ),
        ),
      ),
    );
  }
}

