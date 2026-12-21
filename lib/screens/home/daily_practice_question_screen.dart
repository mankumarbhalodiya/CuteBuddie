import 'package:flutter/material.dart';
import '../../services/daily_practice_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class DailyPracticeQuestionScreen extends StatefulWidget {
  final String subjectTitle;
  final int initialQuestionIndex;

  const DailyPracticeQuestionScreen({
    super.key,
    required this.subjectTitle,
    this.initialQuestionIndex = 0,
  });

  @override
  State<DailyPracticeQuestionScreen> createState() =>
      _DailyPracticeQuestionScreenState();
}

class _DailyPracticeQuestionScreenState
    extends State<DailyPracticeQuestionScreen> {
  late int _index;
  final Map<int, int> _selectedOptions = {};
  bool _isSubmitting = false;
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialQuestionIndex;
    final p = _practice;
    if (p != null && p.questions.isNotEmpty) {
      for (int i = 0; i < p.questions.length; i++) {
        final sub = p.questions[i].submittedOptionIndex;
        if (p.questions[i].attempted && sub != null) {
          _selectedOptions[i] = sub;
        }
      }
      if (p.attemptedCount >= p.totalCount) {
        _showResults = true;
      }
    }
  }

  DailySubjectPractice? get _practice {
    for (final p in DailyPracticeService.instance.subjectPractices) {
      if (p.subjectTitle.toLowerCase() == widget.subjectTitle.toLowerCase()) {
        return p;
      }
    }
    return null;
  }

  Future<void> _submitQuiz(DailySubjectPractice practice) async {
    if (_isSubmitting) return;

    // Ensure every question has an answer
    for (int i = 0; i < practice.questions.length; i++) {
      final q = practice.questions[i];
      if (!q.attempted && !_selectedOptions.containsKey(i)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please answer Question ${i + 1} before submitting.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() => _index = i);
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final unlockedBadges = <AchievementBadge>[];
    for (int i = 0; i < practice.questions.length; i++) {
      final q = practice.questions[i];
      if (!q.attempted) {
        final chosen = _selectedOptions[i]!;
        final result = await DailyPracticeService.instance.submitAnswer(
          subjectTitle: widget.subjectTitle,
          questionId: q.id,
          selectedOptionIndex: chosen,
        );
        unlockedBadges.addAll(result.newlyUnlockedBadges);
      }
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _showResults = true;
    });

    if (unlockedBadges.isNotEmpty) {
      final badge = unlockedBadges.first;
      NotificationService.instance.notify(
        category: AppNotificationCategory.achievement,
        title: 'Badge Unlocked: ${badge.title}',
        body: badge.description,
      );
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Congratulations!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(ctx).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'You unlocked the ${badge.title}!\n\n${badge.description}',
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Awesome!'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText =
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final cardBg = theme.cardColor;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    final practice = _practice;
    if (practice == null || practice.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.subjectTitle)),
        body: const Center(child: Text('No daily quiz questions available.')),
      );
    }

    if (_showResults) {
      return _buildResultView(
        context: context,
        practice: practice,
        primaryText: primaryText,
        secondaryText: secondaryText,
        cardBg: cardBg,
        borderCol: borderCol,
      );
    }

    final safeIdx = _index.clamp(0, practice.questions.length - 1);
    final q = practice.questions[safeIdx];
    final currentSelection = _selectedOptions[safeIdx];
    final isLast = safeIdx == practice.questions.length - 1;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${practice.subjectTitle} · Daily Quiz'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '${safeIdx + 1}/${practice.questions.length}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: primaryText,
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
              LinearProgressIndicator(
                value: (safeIdx + 1) / practice.questions.length,
                minHeight: 4,
                backgroundColor:
                    isDark ? AppTheme.inputFillDark : AppTheme.inputFill,
                valueColor: AlwaysStoppedAnimation<Color>(primaryText),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey<int>(safeIdx),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Question ${safeIdx + 1} of ${practice.questions.length}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        q.question,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ...List.generate(q.options.length, (i) {
                        final isSelected = currentSelection == i;
                        final optBorder = isSelected ? primaryText : borderCol;
                        final optBg = isSelected
                            ? (isDark
                                ? AppTheme.inputFillDark
                                : AppTheme.inputFill)
                            : cardBg;

                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedOptions[safeIdx] = i),
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: optBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: optBorder,
                                width: isSelected ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? primaryText
                                        : Colors.transparent,
                                    border: Border.all(color: optBorder),
                                  ),
                                  child: Text(
                                    String.fromCharCode(65 + i),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? (isDark
                                              ? AppTheme.matchaBrew
                                              : Colors.white)
                                          : primaryText,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    q.options[i],
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: primaryText,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(top: BorderSide(color: borderCol)),
                ),
                child: Row(
                  children: [
                    if (safeIdx > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: OutlinedButton(
                          onPressed: () => setState(() => _index = safeIdx - 1),
                          child: const Text('Prev'),
                        ),
                      ),
                    Expanded(
                      child: isLast
                          ? ElevatedButton(
                              onPressed:
                                  currentSelection == null || _isSubmitting
                                      ? null
                                      : () => _submitQuiz(practice),
                              child: Text(
                                _isSubmitting ? 'Submitting...' : 'Submit Quiz',
                              ),
                            )
                          : ElevatedButton(
                              onPressed: currentSelection == null
                                  ? null
                                  : () => setState(() => _index = safeIdx + 1),
                              child: const Text('Next →'),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultView({
    required BuildContext context,
    required DailySubjectPractice practice,
    required Color primaryText,
    required Color secondaryText,
    required Color cardBg,
    required Color borderCol,
  }) {
    final questions = practice.questions;
    int correctCount = 0;
    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final chosen = q.submittedOptionIndex ?? _selectedOptions[i];
      if (chosen == q.correctOptionIndex) {
        correctCount++;
      }
    }
    final pct = questions.isEmpty
        ? 0
        : ((correctCount / questions.length) * 100).round();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${practice.subjectTitle} · Result'),
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '$correctCount / ${questions.length} Correct',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Score: $pct%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.matchaBrew,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(questions.length, (i) {
                      final q = questions[i];
                      final chosen =
                          q.submittedOptionIndex ?? _selectedOptions[i];
                      final isRight = chosen == q.correctOptionIndex;
                      final chosenText =
                          (chosen != null && chosen < q.options.length)
                              ? '${String.fromCharCode(65 + chosen)}) ${q.options[chosen]}'
                              : 'Not answered';
                      final correctText = q.correctOptionIndex < q.options.length
                          ? '${String.fromCharCode(65 + q.correctOptionIndex)}) ${q.options[q.correctOptionIndex]}'
                          : '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isRight
                                ? const Color(0xFF16A34A)
                                : Colors.redAccent,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${i + 1}. ${q.question}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your Answer: $chosenText',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isRight
                                    ? const Color(0xFF16A34A)
                                    : Colors.redAccent,
                              ),
                            ),
                            if (!isRight) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Correct Answer: $correctText',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: primaryText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(top: BorderSide(color: borderCol)),
                ),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
