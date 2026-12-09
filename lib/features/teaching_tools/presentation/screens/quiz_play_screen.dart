import 'package:flutter/material.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';

/// Calm, zero-pressure in-app classroom play mode for [QuizModel].
/// Features large touch targets, optional teacher read-aloud script banner,
/// gentle explanations on every answer, and a celebratory closing screen.
class QuizPlayScreen extends StatefulWidget {
  final QuizModel quiz;

  const QuizPlayScreen({super.key, required this.quiz});

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  bool _hasSubmittedAnswer = false;
  bool _showReadAloudScript = true;
  bool _isCompleted = false;
  int _correctCount = 0;
  final TextEditingController _shortAnswerCtrl = TextEditingController();

  @override
  void dispose() {
    _shortAnswerCtrl.dispose();
    super.dispose();
  }

  QuizQuestionModel get _currentQuestion => widget.quiz.questions[_currentIndex];

  void _selectOption(int index) {
    if (_hasSubmittedAnswer) return;
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  void _checkAnswer() {
    if (_currentQuestion.options.isNotEmpty && _selectedOptionIndex == null) {
      return;
    }

    var isCorrect = false;
    if (_currentQuestion.options.isNotEmpty) {
      isCorrect = _selectedOptionIndex == _currentQuestion.correctAnswerIndex;
    } else {
      final typed = _shortAnswerCtrl.text.trim().toLowerCase();
      final expected = _currentQuestion.correctAnswerText.trim().toLowerCase();
      isCorrect = typed.isNotEmpty &&
          (typed == expected || expected.contains(typed) || typed.contains(expected));
    }

    setState(() {
      _hasSubmittedAnswer = true;
      if (isCorrect) _correctCount++;
    });
  }

  void _nextQuestion() {
    if (_currentIndex + 1 >= widget.quiz.questions.length) {
      setState(() => _isCompleted = true);
      return;
    }

    setState(() {
      _currentIndex++;
      _selectedOptionIndex = null;
      _hasSubmittedAnswer = false;
      _shortAnswerCtrl.clear();
    });
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _hasSubmittedAnswer = false;
      _isCompleted = false;
      _correctCount = 0;
      _shortAnswerCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.quiz.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: const Center(child: Text('This quiz has no questions yet.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.quiz.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          IconButton(
            tooltip: _showReadAloudScript
                ? 'Hide Read-Aloud Script'
                : 'Show Read-Aloud Script',
            icon: Icon(
              _showReadAloudScript
                  ? Icons.record_voice_over_rounded
                  : Icons.voice_over_off_rounded,
            ),
            onPressed: () {
              setState(() => _showReadAloudScript = !_showReadAloudScript);
            },
          ),
        ],
      ),
      body: _isCompleted ? _buildCelebrationView(theme) : _buildQuestionView(theme),
    );
  }

  Widget _buildQuestionView(ThemeData theme) {
    final q = _currentQuestion;
    final total = widget.quiz.questions.length;
    final progress = (_currentIndex + 1) / total;

    final isMultipleChoice = q.options.isNotEmpty;
    final isCorrect = isMultipleChoice
        ? _selectedOptionIndex == q.correctAnswerIndex
        : _shortAnswerCtrl.text.trim().toLowerCase() ==
            q.correctAnswerText.trim().toLowerCase();

    return Column(
      children: [
        LinearProgressIndicator(
          value: progress,
          minHeight: 6,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentIndex + 1} of $total',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Chip(
                    label: Text(
                      q.difficulty.toUpperCase(),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              if (_showReadAloudScript && q.readAloudText.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.record_voice_over_rounded,
                        size: 20,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Read-Aloud Script',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              q.readAloudText,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              AppCard(
                child: Text(
                  q.question,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (isMultipleChoice)
                ...q.options.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final optionText = entry.value;
                  final isSelected = _selectedOptionIndex == idx;
                  final isRightOption = idx == q.correctAnswerIndex;

                  Color? borderColor;
                  Color? bgColor;
                  IconData? trailingIcon;

                  if (_hasSubmittedAnswer) {
                    if (isRightOption) {
                      borderColor = AppColors.present;
                      bgColor = AppColors.present.withValues(alpha: 0.12);
                      trailingIcon = Icons.check_circle_rounded;
                    } else if (isSelected) {
                      borderColor = Colors.amber.shade700;
                      bgColor = Colors.amber.withValues(alpha: 0.12);
                      trailingIcon = Icons.lightbulb_outline_rounded;
                    }
                  } else if (isSelected) {
                    borderColor = theme.colorScheme.primary;
                    bgColor = theme.colorScheme.primaryContainer.withValues(alpha: 0.45);
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      onTap: _hasSubmittedAnswer ? null : () => _selectOption(idx),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: bgColor ?? theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: borderColor ?? theme.colorScheme.outlineVariant,
                            width: isSelected || (_hasSubmittedAnswer && isRightOption)
                                ? 2
                                : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.surfaceContainerHighest,
                              foregroundColor: isSelected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurface,
                              child: Text(
                                String.fromCharCode(65 + idx),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                optionText,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (trailingIcon != null)
                              Icon(
                                trailingIcon,
                                color: isRightOption
                                    ? AppColors.present
                                    : Colors.amber.shade800,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                })
              else
                TextField(
                  controller: _shortAnswerCtrl,
                  enabled: !_hasSubmittedAnswer,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Type your answer',
                    hintText: 'Share your answer here...',
                  ),
                ),

              if (_hasSubmittedAnswer) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isCorrect
                        ? AppColors.present.withValues(alpha: 0.12)
                        : Colors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isCorrect
                          ? AppColors.present.withValues(alpha: 0.5)
                          : Colors.amber.shade700.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isCorrect
                                ? Icons.star_rounded
                                : Icons.lightbulb_rounded,
                            color: isCorrect
                                ? AppColors.present
                                : Colors.amber.shade800,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isCorrect
                                ? 'Well done!'
                                : 'Good try! Answer: ${q.correctAnswerText}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (q.explanation.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          q.explanation,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _hasSubmittedAnswer
                ? PrimaryButton(
                    label: _currentIndex + 1 >= total
                        ? 'Finish Quiz'
                        : 'Next Question',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _nextQuestion,
                  )
                : PrimaryButton(
                    label: 'Check Answer',
                    icon: Icons.check_rounded,
                    onPressed: (isMultipleChoice && _selectedOptionIndex == null)
                        ? null
                        : _checkAnswer,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildCelebrationView(ThemeData theme) {
    final total = widget.quiz.questions.length;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.present.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 48,
                color: AppColors.present,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Quiz Complete!',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.quiz.celebrationMessage,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Chip(
              label: Text(
                'Score: $_correctCount / $total',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              onPressed: _restartQuiz,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Quiz Overview'),
            ),
          ],
        ),
      ),
    );
  }
}
