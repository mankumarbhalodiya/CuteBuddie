import 'package:flutter/material.dart';
import '../../services/daily_practice_service.dart';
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
  int? _selectedOption;
  DailyAttemptResult? _attemptResult;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialQuestionIndex;
  }

  DailySubjectPractice? get _practice {
    for (final p in DailyPracticeService.instance.subjectPractices) {
      if (p.subjectTitle.toLowerCase() == widget.subjectTitle.toLowerCase()) {
        return p;
      }
    }
    return null;
  }

  Future<void> _submit(DailyQuestionItem q) async {
    if (_selectedOption == null || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final result = await DailyPracticeService.instance.submitAnswer(
      subjectTitle: widget.subjectTitle,
      questionId: q.id,
      selectedOptionIndex: _selectedOption!,
    );

    if (!mounted) return;
    setState(() {
      _attemptResult = result;
      _isSubmitting = false;
    });

    if (result.newlyUnlockedBadges.isNotEmpty) {
      final badge = result.newlyUnlockedBadges.first;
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
    final secondaryText = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final cardBg = theme.cardColor;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    final practice = _practice;
    if (practice == null || practice.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.subjectTitle)),
        body: const Center(child: Text('No daily practice questions available.')),
      );
    }

    final safeIdx = _index.clamp(0, practice.questions.length - 1);
    final q = practice.questions[safeIdx];
    final hasSubmitted = _attemptResult != null || q.attempted;
    final chosenIndex = _attemptResult != null
        ? _selectedOption
        : q.submittedOptionIndex;
    final isCorrect = _attemptResult?.isCorrect ?? q.isCorrect ?? false;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${practice.subjectTitle} · Daily Practice'),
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
                backgroundColor: isDark ? AppTheme.inputFillDark : AppTheme.inputFill,
                valueColor: AlwaysStoppedAnimation<Color>(primaryText),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: SingleChildScrollView(
                    key: ValueKey<int>(safeIdx),
                    padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _BadgeChip(
                            label: q.topic,
                            bg: cardBg,
                            border: borderCol,
                            textColor: primaryText,
                          ),
                          _BadgeChip(
                            label: q.difficulty,
                            bg: cardBg,
                            border: borderCol,
                            textColor: secondaryText,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        q.question,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                          height: 1.4,
                        ),
                      ),
                      if (q.example != null && q.example!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.inputFillDark : AppTheme.inputFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderCol),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                q.example!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: primaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (q.constraint != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  q.constraint!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ...List.generate(q.options.length, (i) {
                        final isSelected = hasSubmitted
                            ? chosenIndex == i
                            : _selectedOption == i;
                        final isRightOption = i == q.correctOptionIndex;

                        Color optBorder = borderCol;
                        Color optBg = cardBg;
                        if (hasSubmitted) {
                          if (isRightOption) {
                            optBorder = const Color(0xFF16A34A);
                            optBg = const Color(0xFF16A34A).withValues(alpha: 0.10);
                          } else if (isSelected && !isRightOption) {
                            optBorder = Colors.redAccent;
                            optBg = Colors.redAccent.withValues(alpha: 0.08);
                          }
                        } else if (isSelected) {
                          optBorder = primaryText;
                          optBg = isDark ? AppTheme.inputFillDark : AppTheme.inputFill;
                        }

                        return GestureDetector(
                          onTap: hasSubmitted
                              ? null
                              : () => setState(() => _selectedOption = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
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
                                width: isSelected || (hasSubmitted && isRightOption)
                                    ? 1.6
                                    : 1,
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
                                          ? (isDark ? AppTheme.matchaBrew : Colors.white)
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
                      if (hasSubmitted) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isCorrect
                                ? const Color(0xFF16A34A).withValues(alpha: 0.10)
                                : Colors.redAccent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCorrect
                                  ? const Color(0xFF16A34A)
                                  : Colors.redAccent,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCorrect
                                    ? 'Correct! Attempt recorded.'
                                    : 'Incorrect — Attempt recorded. Correct answer: ${String.fromCharCode(65 + q.correctOptionIndex)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: isCorrect
                                      ? const Color(0xFF15803D)
                                      : Colors.redAccent,
                                ),
                              ),
                              if (q.explanation.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  q.explanation,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: primaryText,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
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
                          onPressed: () {
                            setState(() {
                              _index = safeIdx - 1;
                              _selectedOption = null;
                              _attemptResult = null;
                            });
                          },
                          child: const Text('Prev'),
                        ),
                      ),
                    Expanded(
                      child: hasSubmitted
                          ? ElevatedButton(
                              onPressed: () {
                                if (safeIdx < practice.questions.length - 1) {
                                  setState(() {
                                    _index = safeIdx + 1;
                                    _selectedOption = null;
                                    _attemptResult = null;
                                  });
                                } else {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: Text(
                                safeIdx < practice.questions.length - 1
                                    ? 'Next Question →'
                                    : 'Finish Practice',
                              ),
                            )
                          : ElevatedButton(
                              onPressed: _selectedOption == null || _isSubmitting
                                  ? null
                                  : () => _submit(q),
                              child: Text(
                                _isSubmitting ? 'Submitting...' : 'Submit Answer',
                              ),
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
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color border;
  final Color textColor;

  const _BadgeChip({
    required this.label,
    required this.bg,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

