import 'package:flutter/material.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

/// Interactive student-facing worksheet view.
/// Answers are NEVER revealed until the student submits an answer for that question.
class InteractiveWorksheetView extends StatefulWidget {
  final WorksheetModel worksheet;

  const InteractiveWorksheetView({super.key, required this.worksheet});

  @override
  State<InteractiveWorksheetView> createState() =>
      _InteractiveWorksheetViewState();
}

class _InteractiveWorksheetViewState extends State<InteractiveWorksheetView> {
  final Map<int, TextEditingController> _textControllers = {};
  final Map<int, String?> _selectedOptions = {};
  final Map<int, Map<int, int?>> _matchingSelections = {};
  final Map<int, List<String>> _shuffledRightOptions = {};
  final Map<int, List<MatchingPairModel>> _resolvedPairs = {};
  final Map<int, List<_DrawingStroke>> _drawingStrokes = {};
  final Map<int, Color> _drawingColors = {};
  final Map<int, bool> _drawingPendingReview = {};
  final Map<int, bool> _submittedQuestions = {};
  final Map<int, bool> _correctQuestions = {};
  final Map<int, bool> _showHint = {};

  @override
  void initState() {
    super.initState();
    _initQuestionStates();
  }

  @override
  void didUpdateWidget(covariant InteractiveWorksheetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.worksheet.title != widget.worksheet.title ||
        oldWidget.worksheet.totalQuestions != widget.worksheet.totalQuestions) {
      _initQuestionStates();
    }
  }

  List<MatchingPairModel> _extractPairs(WorksheetQuestionModel q) {
    if (q.matchingPairs.isNotEmpty) return q.matchingPairs;
    final parsed = <MatchingPairModel>[];
    for (final opt in q.options) {
      final parts = opt.split(RegExp(r'\s*(?:->|↔|:|=|-)\s*'));
      if (parts.length >= 2) {
        parsed.add(MatchingPairModel(
          left: parts.first.trim(),
          right: parts.sublist(1).join(' - ').trim(),
        ));
      }
    }
    return parsed;
  }

  void _initQuestionStates() {
    for (final section in widget.worksheet.sections) {
      for (final q in section.questions) {
        _textControllers.putIfAbsent(q.questionNumber, () => TextEditingController());
        final pairs = _extractPairs(q);
        if (pairs.isNotEmpty) {
          _resolvedPairs[q.questionNumber] = pairs;
          if (!_shuffledRightOptions.containsKey(q.questionNumber)) {
            final rights = pairs.map((p) => p.right).toList();
            if (rights.length > 1) {
              final rotated = [...rights.skip(1), rights.first];
              _shuffledRightOptions[q.questionNumber] = rotated;
            } else {
              _shuffledRightOptions[q.questionNumber] = rights;
            }
            _matchingSelections.putIfAbsent(q.questionNumber, () => {});
          }
        }
        _drawingStrokes.putIfAbsent(q.questionNumber, () => []);
        _drawingColors.putIfAbsent(q.questionNumber, () => Colors.black87);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  void _submitTextQuestion(WorksheetQuestionModel q) {
    final typed = _textControllers[q.questionNumber]?.text ?? '';
    if (typed.trim().isEmpty) return;

    final normTyped = _normalize(typed);
    final normAnswer = _normalize(q.answer);
    final isCorrect = normAnswer.isNotEmpty &&
        (normTyped == normAnswer ||
            normAnswer.contains(normTyped) ||
            normTyped.contains(normAnswer));

    setState(() {
      _submittedQuestions[q.questionNumber] = true;
      _correctQuestions[q.questionNumber] = isCorrect;
    });
  }

  void _submitOptionQuestion(WorksheetQuestionModel q) {
    final selected = _selectedOptions[q.questionNumber];
    if (selected == null) return;

    final normSelected = _normalize(selected);
    final normAnswer = _normalize(q.answer);
    final isCorrect = normAnswer.isNotEmpty &&
        (normSelected == normAnswer ||
            normAnswer.contains(normSelected) ||
            normSelected.contains(normAnswer));

    setState(() {
      _submittedQuestions[q.questionNumber] = true;
      _correctQuestions[q.questionNumber] = isCorrect;
    });
  }

  void _submitMatchingQuestion(WorksheetQuestionModel q) {
    final pairs = _resolvedPairs[q.questionNumber] ?? q.matchingPairs;
    final rightOptions = _shuffledRightOptions[q.questionNumber] ?? const [];
    final selections = _matchingSelections[q.questionNumber] ?? {};
    if (pairs.isEmpty ||
        selections.length < pairs.length ||
        selections.values.any((v) => v == null)) {
      return;
    }

    var allCorrect = true;
    for (var i = 0; i < pairs.length; i++) {
      final expected = _normalize(pairs[i].right);
      final chosenIdx = selections[i];
      final chosenText = (chosenIdx != null &&
              chosenIdx >= 0 &&
              chosenIdx < rightOptions.length)
          ? rightOptions[chosenIdx]
          : '';
      if (expected != _normalize(chosenText)) {
        allCorrect = false;
        break;
      }
    }

    setState(() {
      _submittedQuestions[q.questionNumber] = true;
      _correctQuestions[q.questionNumber] = allCorrect;
    });
  }

  void _requestDrawingReview(WorksheetQuestionModel q) {
    final strokes = _drawingStrokes[q.questionNumber] ?? [];
    final totalPoints = strokes.fold<int>(0, (sum, s) => sum + s.points.length);
    if (totalPoints < 12) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please draw a little more before checking.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _drawingPendingReview[q.questionNumber] = true;
    });
  }

  void _confirmDrawingResult(WorksheetQuestionModel q, {required bool matches}) {
    if (!matches) {
      setState(() {
        _drawingPendingReview[q.questionNumber] = false;
        _drawingStrokes[q.questionNumber]?.clear();
      });
      return;
    }

    setState(() {
      _drawingPendingReview[q.questionNumber] = false;
      _submittedQuestions[q.questionNumber] = true;
      _correctQuestions[q.questionNumber] = true;
    });
  }

  void _resetAll() {
    setState(() {
      for (final c in _textControllers.values) {
        c.clear();
      }
      _selectedOptions.clear();
      for (final m in _matchingSelections.values) {
        m.clear();
      }
      for (final s in _drawingStrokes.values) {
        s.clear();
      }
      _drawingPendingReview.clear();
      _submittedQuestions.clear();
      _correctQuestions.clear();
      _showHint.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ws = widget.worksheet;
    final large = ws.isLargePrintFriendly;
    final total = ws.totalQuestions;
    final completed = _submittedQuestions.values.where((v) => v).length;
    final correctCount = _correctQuestions.values.where((v) => v).length;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // Student Header Card
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ws.title,
                      style: (large
                              ? theme.textTheme.headlineSmall
                              : theme.textTheme.titleLarge)
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (completed > 0)
                    TextButton.icon(
                      onPressed: _resetAll,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Reset'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                ws.instructions,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: large ? 16 : 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: total > 0 ? completed / total : 0,
                minHeight: 6,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              const SizedBox(height: 6),
              Text(
                '$completed of $total completed${completed > 0 ? ' • $correctCount correct' : ''}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        for (final section in ws.sections) ...[
          Text(
            section.sectionTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: large ? 19 : 16,
            ),
          ),
          if (section.instructions.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              section.instructions,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: large ? 15 : 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final q in section.questions) _buildInteractiveQuestion(theme, q, large),
          const SizedBox(height: AppSpacing.md),
        ],

        if (completed == total && total > 0)
          AppCard(
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 48,
                  color: AppColors.present,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Worksheet Complete!',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You got $correctCount out of $total!',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Try Again',
                  icon: Icons.replay_rounded,
                  onPressed: _resetAll,
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildInteractiveQuestion(
    ThemeData theme,
    WorksheetQuestionModel q,
    bool large,
  ) {
    final isSubmitted = _submittedQuestions[q.questionNumber] ?? false;
    final isCorrect = _correctQuestions[q.questionNumber] ?? false;
    final hintVisible = _showHint[q.questionNumber] ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: isSubmitted
                      ? (isCorrect ? AppColors.present : Colors.amber.shade700)
                      : theme.colorScheme.primaryContainer,
                  child: Text(
                    '${q.questionNumber}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSubmitted
                          ? Colors.white
                          : theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    WorksheetQuestionTypes.labels[q.type] ?? q.type,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (q.hint != null && q.hint!.isNotEmpty && !isSubmitted)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showHint[q.questionNumber] = !hintVisible;
                      });
                    },
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
                    label: Text(hintVisible ? 'Hide Hint' : 'Hint'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              q.prompt,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: large ? 18 : 15,
                height: 1.4,
              ),
            ),
            if (hintVisible && q.hint != null && q.hint!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  'Hint: ${q.hint}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),

            // Question Input Body
            _buildQuestionInput(theme, q, isSubmitted, large),

            // Feedback Banner (ONLY shown AFTER student submits)
            if (isSubmitted) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFeedbackBanner(theme, q, isCorrect),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionInput(
    ThemeData theme,
    WorksheetQuestionModel q,
    bool isSubmitted,
    bool large,
  ) {
    // 1. Drawing Prompt
    if (q.type == WorksheetQuestionTypes.drawingPrompt) {
      return _buildDrawingCanvas(theme, q, isSubmitted);
    }

    // 2. Match the Following
    if (q.type == WorksheetQuestionTypes.matchTheFollowing) {
      final pairs = _resolvedPairs[q.questionNumber] ?? _extractPairs(q);
      if (pairs.isEmpty) {
        final ctrl = _textControllers.putIfAbsent(
          q.questionNumber,
          () => TextEditingController(),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              enabled: !isSubmitted,
              maxLines: 2,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Type your matching pairs',
                hintText: 'e.g. 1-A, 2-B, 3-C',
              ),
            ),
            if (!isSubmitted) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: ctrl.text.trim().isNotEmpty
                      ? () => _submitTextQuestion(q)
                      : null,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Check Matches'),
                ),
              ),
            ],
          ],
        );
      }

      final rightOptions =
          _shuffledRightOptions[q.questionNumber] ??
              pairs.map((p) => p.right).toList();
      final selections = _matchingSelections[q.questionNumber] ?? {};
      final allPicked = selections.length == pairs.length &&
          selections.values.every((v) => v != null);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...List.generate(pairs.length, (i) {
            final pair = pairs[i];
            final chosenIdx = selections[i];
            final chosenText = (chosenIdx != null &&
                    chosenIdx >= 0 &&
                    chosenIdx < rightOptions.length)
                ? rightOptions[chosenIdx]
                : '';
            final pairCorrect =
                isSubmitted && _normalize(chosenText) == _normalize(pair.right);

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        '${i + 1}. ${pair.left}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: large ? 16 : 14,
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.arrow_forward_rounded, size: 18),
                  ),
                  Expanded(
                    flex: 6,
                    child: DropdownButtonFormField<int>(
                      initialValue: chosenIdx,
                      isExpanded: true,
                      decoration: InputDecoration(
                        hintText: 'Select match',
                        isDense: true,
                        enabledBorder: isSubmitted
                            ? OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: pairCorrect
                                      ? AppColors.present
                                      : Colors.amber.shade700,
                                  width: 1.5,
                                ),
                              )
                            : null,
                      ),
                      items: List.generate(
                        rightOptions.length,
                        (optIdx) => DropdownMenuItem<int>(
                          value: optIdx,
                          child: Text(
                            rightOptions[optIdx],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      onChanged: isSubmitted
                          ? null
                          : (val) {
                              setState(() {
                                _matchingSelections.putIfAbsent(
                                    q.questionNumber, () => {});
                                _matchingSelections[q.questionNumber]![i] = val;
                              });
                            },
                    ),
                  ),
                ],
              ),
            );
          }),
          if (!isSubmitted) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: allPicked ? () => _submitMatchingQuestion(q) : null,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Check Matches'),
              ),
            ),
          ],
        ],
      );
    }

    // 3. Circle / Tick or True / False
    if (q.type == WorksheetQuestionTypes.circleOrTick ||
        q.type == WorksheetQuestionTypes.trueFalse ||
        q.options.isNotEmpty) {
      final options = q.options.isNotEmpty
          ? q.options
          : const ['True', 'False'];
      final selected = _selectedOptions[q.questionNumber];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...options.map((opt) {
            final isSelected = selected == opt;
            final isRight = _normalize(opt) == _normalize(q.answer) ||
                _normalize(q.answer).contains(_normalize(opt));

            Color? borderColor;
            Color? bgColor;
            if (isSubmitted) {
              if (isRight) {
                borderColor = AppColors.present;
                bgColor = AppColors.present.withValues(alpha: 0.12);
              } else if (isSelected) {
                borderColor = Colors.amber.shade700;
                bgColor = Colors.amber.withValues(alpha: 0.12);
              }
            } else if (isSelected) {
              borderColor = theme.colorScheme.primary;
              bgColor = theme.colorScheme.primaryContainer.withValues(alpha: 0.4);
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: isSubmitted
                    ? null
                    : () {
                        setState(() {
                          _selectedOptions[q.questionNumber] = opt;
                        });
                      },
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: borderColor ?? theme.colorScheme.outlineVariant,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          opt,
                          style: TextStyle(fontSize: large ? 17 : 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (!isSubmitted) ...[
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    selected != null ? () => _submitOptionQuestion(q) : null,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Check Answer'),
              ),
            ),
          ],
        ],
      );
    }

    // 4. Fill in the Blanks / Short Answer (TextField)
    final ctrl = _textControllers.putIfAbsent(
      q.questionNumber,
      () => TextEditingController(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: ctrl,
          enabled: !isSubmitted,
          maxLines: q.type == WorksheetQuestionTypes.shortAnswer ? 3 : 1,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Type your answer here',
            hintText: 'Enter your answer...',
          ),
        ),
        if (!isSubmitted) ...[
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: ctrl.text.trim().isNotEmpty
                  ? () => _submitTextQuestion(q)
                  : null,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Check Answer'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDrawingCanvas(
    ThemeData theme,
    WorksheetQuestionModel q,
    bool isSubmitted,
  ) {
    final strokes = _drawingStrokes.putIfAbsent(q.questionNumber, () => []);
    final currentColor = _drawingColors[q.questionNumber] ?? Colors.black87;
    const palette = [
      Colors.black87,
      Color(0xFF1565C0),
      Color(0xFF2E7D32),
      Color(0xFFC62828),
      Color(0xFFEF6C00),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isSubmitted)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                ...palette.map((color) {
                  final selected = currentColor == color;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() => _drawingColors[q.questionNumber] = color);
                      },
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? theme.colorScheme.primary
                                : Colors.grey.shade400,
                            width: selected ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const Spacer(),
                TextButton.icon(
                  onPressed: strokes.isEmpty
                      ? null
                      : () {
                          setState(() {
                            strokes.removeLast();
                          });
                        },
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: const Text('Undo'),
                ),
                TextButton.icon(
                  onPressed: strokes.isEmpty
                      ? null
                      : () {
                          setState(() {
                            strokes.clear();
                          });
                        },
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  label: const Text('Clear'),
                ),
              ],
            ),
          ),
        Container(
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: isSubmitted
                  ? null
                  : (event) {
                      setState(() {
                        strokes.add(
                          _DrawingStroke(
                            color: currentColor,
                            points: [event.localPosition],
                          ),
                        );
                      });
                    },
              onPointerMove: isSubmitted
                  ? null
                  : (event) {
                      if (!event.down) return;
                      setState(() {
                        if (strokes.isEmpty) {
                          strokes.add(
                            _DrawingStroke(
                              color: currentColor,
                              points: [event.localPosition],
                            ),
                          );
                        } else {
                          strokes.last.points.add(event.localPosition);
                        }
                      });
                    },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: _WorksheetCanvasPainter(strokes: List.of(strokes)),
                  ),
                  if (strokes.isEmpty)
                    const IgnorePointer(
                      child: Center(
                        child: Text(
                          'Draw here with your finger or mouse',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (!isSubmitted) ...[
          const SizedBox(height: AppSpacing.sm),
          if (!(_drawingPendingReview[q.questionNumber] ?? false))
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: strokes.isNotEmpty
                    ? () => _requestDrawingReview(q)
                    : null,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Done Drawing'),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Check Your Drawing',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    q.answer.isNotEmpty
                        ? 'Expected: ${q.answer}'
                        : 'Does your drawing match: "${q.prompt}"?',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _confirmDrawingResult(q, matches: false),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Try Again'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _confirmDrawingResult(q, matches: true),
                          icon: const Icon(Icons.check_circle_outline, size: 18),
                          label: const Text('Matches Prompt'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildFeedbackBanner(
    ThemeData theme,
    WorksheetQuestionModel q,
    bool isCorrect,
  ) {
    final isDrawing = q.type == WorksheetQuestionTypes.drawingPrompt;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isCorrect
            ? AppColors.present.withValues(alpha: 0.12)
            : Colors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.sm),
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
                isCorrect ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: isCorrect ? AppColors.present : Colors.amber.shade800,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDrawing
                      ? 'Great drawing!'
                      : (isCorrect ? 'Correct! Well done!' : 'Not quite right'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (!isCorrect && q.answer.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Correct Answer: ${q.answer}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (q.explanation != null && q.explanation!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(q.explanation!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _DrawingStroke {
  final Color color;
  final List<Offset> points;

  _DrawingStroke({required this.color, required this.points});
}

class _WorksheetCanvasPainter extends CustomPainter {
  final List<_DrawingStroke> strokes;

  _WorksheetCanvasPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, 2.0, paint);
      } else {
        final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
        for (var i = 1; i < stroke.points.length; i++) {
          path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WorksheetCanvasPainter oldDelegate) => true;
}
