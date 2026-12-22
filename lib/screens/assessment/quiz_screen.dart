import 'package:flutter/material.dart';
import '../../models/assessment.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import 'assessment_result_screen.dart';

class QuizScreen extends StatefulWidget {
  final Assessment assessment;
  final UserBasicInfo? basicInfo;

  const QuizScreen({
    super.key,
    required this.assessment,
    this.basicInfo,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Map<String, int> _userAnswers = {};
  int? _selectedOptionIndex;
  bool _isSubmitting = false;
  bool _isTerminated = false;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isSubmitting || _isTerminated) return;

    // Detect switching away or backgrounding the app (ignore brief 'inactive' from notification shade / calls)
    if (state == AppLifecycleState.paused) {
      _handleInterruption();
    }
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _userAnswers.clear();
      _selectedOptionIndex = null;
      _isTerminated = false;
      _isSubmitting = false;
      _showHint = false;
    });
  }

  void _handleInterruption() {
    if (_isTerminated || _isSubmitting || !mounted) return;
    setState(() {
      _isTerminated = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final textPrimary = Theme.of(dialogContext).colorScheme.onSurface;
        final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
        return AlertDialog(
          backgroundColor: Theme.of(dialogContext).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 28),
              const SizedBox(width: 10),
              Text(
                'Assessment Terminated',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Leaving or switching away from the application is not permitted during an active assessment to maintain testing integrity.\n\nYour quiz session has ended and no score was recorded. You can restart fresh whenever you are ready.',
            style: TextStyle(fontSize: 14, color: textSecondary, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Dismiss dialog
                Navigator.of(context).pop(); // Return to previous screen
              },
              child: const Text(
                'Exit',
                style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Dismiss dialog
                _restartQuiz(); // Restart quiz from Question 1
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.matchaBrew,
                foregroundColor: AppTheme.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleOptionSelect(int index) {
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  void _goToNextQuestion() async {
    if (_selectedOptionIndex == null) return;

    final currentQuestion = widget.assessment.questions[_currentIndex];
    _userAnswers[currentQuestion.id] = _selectedOptionIndex!;

    final isLast = _currentIndex == widget.assessment.totalQuestions - 1;

    if (isLast) {
      // Submit assessment
      setState(() => _isSubmitting = true);

      // Brief simulated calculation delay for smooth transition
      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;

      final result = AssessmentService.instance.evaluateAndSave(
        assessmentId: widget.assessment.id,
        skillTitle: widget.assessment.skillTitle,
        skillCategory: widget.assessment.skillCategory,
        questions: widget.assessment.questions,
        userAnswers: _userAnswers,
        basicInfo: widget.basicInfo,
      );

      await QuizReportService.instance.saveReportFromAssessment(
        assessment: widget.assessment,
        result: result,
        userAnswers: _userAnswers,
      );

      CourseTrackingService.instance.updateQuizResult(
        skillTitle: result.skillTitle,
        earnedPoints: result.earnedPoints,
        totalPoints: result.totalPoints,
        percentage: result.percentage.toInt(),
        level: result.level.displayName,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AssessmentResultScreen(result: result),
        ),
      );
    } else {
      setState(() {
        _currentIndex++;
        final nextQuestionId = widget.assessment.questions[_currentIndex].id;
        _selectedOptionIndex = _userAnswers[nextQuestionId];
        _showHint = false;
      });
    }
  }

  Future<void> _confirmExitQuiz() async {
    if (_isSubmitting || _isTerminated || !mounted) return;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final textPrimary = Theme.of(dialogContext).colorScheme.onSurface;
        final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
        return AlertDialog(
          backgroundColor: Theme.of(dialogContext).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.exit_to_app_rounded, color: AppTheme.matchaBrew, size: 24),
              const SizedBox(width: 10),
              Text(
                'Exit Quiz?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to exit the ${widget.assessment.skillTitle} quiz?\n\nYour current progress (${_currentIndex + 1} of ${widget.assessment.totalQuestions} questions) will not be saved.',
            style: TextStyle(fontSize: 14, color: textSecondary, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Continue Quiz',
                style: TextStyle(
                  color: AppTheme.matchaBrew,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: AppTheme.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Exit Quiz'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      _isTerminated = true;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.assessment.questions;
    final currentQuestion = questions[_currentIndex];
    final totalQuestions = questions.length;
    final isLast = _currentIndex == totalQuestions - 1;
    final progress = (_currentIndex + 1) / totalQuestions;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).cardColor;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExitQuiz();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: TextButton.icon(
            onPressed: _confirmExitQuiz,
            icon: Icon(Icons.close_rounded, size: 18, color: textPrimary),
            label: Text(
              'Exit',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(left: 10),
            ),
          ),
          leadingWidth: 78,
          title: Text(widget.assessment.skillTitle),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentIndex + 1}/$totalQuestions',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppTheme.matchaBrew,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: AmbientBackground(
          child: SafeArea(
            child: Column(
              children: [
                // Top Progress Bar
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: AppTheme.inputFill,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaBrew),
                ),

                // Question Content Area
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Topic Badge (difficulty & points hidden during assessment)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.matchaBrew.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.bookmark_outline_rounded,
                                      size: 14, color: AppTheme.matchaBrew),
                                  const SizedBox(width: 6),
                                  Text(
                                    currentQuestion.topic,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.matchaBrew,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Question Title
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Container(
                            key: ValueKey<String>(currentQuestion.id),
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderCol),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.08 : 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Question ${_currentIndex + 1} of $totalQuestions',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white54 : AppTheme.textMuted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  currentQuestion.question,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Optional Hint Button
                        if (currentQuestion.hint != null) ...[
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () {
                                setState(() => _showHint = !_showHint);
                              },
                              icon: Icon(
                                _showHint ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
                                size: 16,
                                color: Colors.amber.shade800,
                              ),
                              label: Text(
                                _showHint ? 'Hide Hint' : 'View Hint',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.amber.shade300 : Colors.amber.shade900,
                                ),
                              ),
                            ),
                          ),
                          if (_showHint)
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.amber.withValues(alpha: 0.14)
                                    : Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.amber.withValues(alpha: 0.35)
                                      : Colors.amber.shade200,
                                ),
                              ),
                              child: Text(
                                '💡 Hint: ${currentQuestion.hint}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.amber.shade200 : Colors.brown.shade800,
                                  height: 1.4,
                                ),
                              ),
                            ),
                        ],

                        // 4 Options
                        Text(
                          'Select your answer:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),

                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: currentQuestion.options.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final optionText = currentQuestion.options[index];
                            final isSelected = _selectedOptionIndex == index;
                            final optionLabel = String.fromCharCode(65 + index); // A, B, C, D

                            return InkWell(
                              onTap: () => _handleOptionSelect(index),
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.matchaBrew.withValues(alpha: isDark ? 0.18 : 0.1)
                                      : cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected ? AppTheme.matchaBrew : borderCol,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppTheme.matchaBrew
                                            : (isDark
                                                ? Colors.white.withValues(alpha: 0.08)
                                                : AppTheme.inputFill),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        optionLabel,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: isSelected ? AppTheme.white : textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        optionText,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                          color: textPrimary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Bar
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardBg,
                    border: Border(top: BorderSide(color: borderCol)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (_selectedOptionIndex == null || _isSubmitting)
                          ? null
                          : _goToNextQuestion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.matchaBrew,
                        foregroundColor: AppTheme.white,
                        disabledBackgroundColor:
                            isDark ? Colors.white12 : AppTheme.borderLight,
                        disabledForegroundColor:
                            isDark ? Colors.white38 : AppTheme.textMuted,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.white),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isLast ? 'Submit Assessment' : 'Next Question',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isLast ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
