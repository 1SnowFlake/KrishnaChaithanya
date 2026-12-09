import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/core/widgets/section_header.dart';
import 'package:slkc_app/features/attendance/presentation/providers/attendance_provider.dart';
import 'package:slkc_app/features/teaching_tools/data/services/quiz_pdf_service.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';
import 'package:slkc_app/features/teaching_tools/presentation/providers/teaching_tools_provider.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/quiz_play_screen.dart';

/// Displays the generated Classroom Quiz with:
/// - In-app Classroom Play Mode launcher
/// - Question-level editing & deletion
/// - Print / Share PDF (with optional Teacher Answer Key)
/// - Attach to Class & Save to My Library
class QuizResultScreen extends ConsumerStatefulWidget {
  final QuizModel quiz;

  const QuizResultScreen({super.key, required this.quiz});

  @override
  ConsumerState<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends ConsumerState<QuizResultScreen> {
  bool _showAnswerKey = false;
  bool _includeAnswerKeyInPdf = false;
  bool _isExporting = false;
  String? _selectedClassId;

  @override
  void initState() {
    super.initState();
    _selectedClassId = widget.quiz.classId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = ref.read(quizProvider).quiz;
      if (current == null || current.title != widget.quiz.title) {
        ref.read(quizProvider.notifier).setQuiz(widget.quiz);
      }
    });
  }

  Future<void> _exportPdf({required bool shareOnly}) async {
    final quiz = ref.read(quizProvider).quiz ?? widget.quiz;
    setState(() => _isExporting = true);
    try {
      if (shareOnly) {
        await QuizPdfService.shareQuiz(
          quiz,
          includeAnswerKey: _includeAnswerKeyInPdf,
        );
      } else {
        await QuizPdfService.printQuiz(
          quiz,
          includeAnswerKey: _includeAnswerKeyInPdf,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF export failed: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _saveQuiz() async {
    final savedId = await ref
        .read(quizProvider.notifier)
        .save(classId: _selectedClassId);
    if (!mounted) return;

    final err = ref.read(quizProvider).errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (savedId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quiz saved to your library!'),
          backgroundColor: AppColors.present,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openEditQuizHeaderDialog(QuizModel quiz) {
    final titleCtrl = TextEditingController(text: quiz.title);
    final celebrationCtrl = TextEditingController(text: quiz.celebrationMessage);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Quiz Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Quiz Title'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: celebrationCtrl,
                maxLines: 2,
                decoration:
                    const InputDecoration(labelText: 'Celebration Message'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(quizProvider.notifier).updateQuiz(
                    quiz.copyWith(
                      title: titleCtrl.text.trim().isNotEmpty
                          ? titleCtrl.text.trim()
                          : quiz.title,
                      celebrationMessage: celebrationCtrl.text.trim(),
                    ),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openEditQuestionDialog(int index, QuizQuestionModel q) {
    final questionCtrl = TextEditingController(text: q.question);
    final explanationCtrl = TextEditingController(text: q.explanation);
    final readAloudCtrl = TextEditingController(text: q.readAloudText);
    var selectedCorrectIndex = q.correctAnswerIndex;
    final optionCtrls = q.options
        .map((opt) => TextEditingController(text: opt))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Question ${q.questionNumber}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: questionCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Question'),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (optionCtrls.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Options (select the correct answer):',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...optionCtrls.asMap().entries.map((entry) {
                    final optIdx = entry.key;
                    return RadioListTile<int>(
                      contentPadding: EdgeInsets.zero,
                      value: optIdx,
                      groupValue: selectedCorrectIndex,
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedCorrectIndex = val);
                        }
                      },
                      title: TextField(
                        controller: entry.value,
                        decoration: InputDecoration(
                          labelText: 'Option ${String.fromCharCode(65 + optIdx)}',
                          isDense: true,
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: explanationCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Gentle Explanation'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: readAloudCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Read-Aloud Script'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final updatedOptions = optionCtrls
                    .map((c) => c.text.trim())
                    .where((t) => t.isNotEmpty)
                    .toList();
                final safeIdx = updatedOptions.isEmpty
                    ? 0
                    : selectedCorrectIndex.clamp(0, updatedOptions.length - 1);
                final updatedAnswerText = updatedOptions.isNotEmpty
                    ? updatedOptions[safeIdx]
                    : q.correctAnswerText;

                ref.read(quizProvider.notifier).editQuestion(
                      index,
                      q.copyWith(
                        question: questionCtrl.text.trim(),
                        options: updatedOptions,
                        correctAnswerIndex: safeIdx,
                        correctAnswerText: updatedAnswerText,
                        explanation: explanationCtrl.text.trim(),
                        readAloudText: readAloudCtrl.text.trim(),
                      ),
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(quizProvider);
    final quiz = state.quiz ?? widget.quiz;
    final classesAsync = ref.watch(teacherClassesProvider);
    final isSaved = state.savedId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classroom Quiz'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          IconButton(
            tooltip: 'Edit Title & Message',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _openEditQuizHeaderDialog(quiz),
          ),
          IconButton(
            tooltip: 'Print PDF',
            icon: const Icon(Icons.print_outlined),
            onPressed: _isExporting ? null : () => _exportPdf(shareOnly: false),
          ),
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: _isExporting ? null : () => _exportPdf(shareOnly: true),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Header Summary Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(
                      label: Text('${quiz.subject} • ${quiz.grade}'),
                      visualDensity: VisualDensity.compact,
                    ),
                    Chip(
                      label: Text('${quiz.questions.length} Questions'),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (quiz.timeLimitMinutes > 0)
                      Chip(
                        label: Text('${quiz.timeLimitMinutes} min pacing'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Play Quiz In-App',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuizPlayScreen(quiz: quiz),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Answer Key Toggles (hidden by default so kids don't see answers)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show Teacher Answer Key'),
            subtitle: const Text('Keep off when kids are viewing the screen'),
            value: _showAnswerKey,
            onChanged: (v) => setState(() => _showAnswerKey = v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include Teacher Answer Key in PDF'),
            value: _includeAnswerKeyInPdf,
            onChanged: (v) => setState(() => _includeAnswerKeyInPdf = v),
          ),
          const SizedBox(height: AppSpacing.sm),

          const SectionHeader(title: 'Questions'),
          const SizedBox(height: AppSpacing.sm),

          ...quiz.questions.asMap().entries.map((entry) {
            final idx = entry.key;
            final q = entry.value;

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
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            '${q.questionNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            QuizQuestionTypes.labels[q.type] ?? q.type,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit question',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openEditQuestionDialog(idx, q),
                        ),
                        if (quiz.questions.length > 1)
                          IconButton(
                            tooltip: 'Delete question',
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => ref
                                .read(quizProvider.notifier)
                                .deleteQuestion(idx),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      q.question,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (q.options.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...q.options.asMap().entries.map((opt) {
                        final isCorrect =
                            _showAnswerKey && opt.key == q.correctAnswerIndex;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                isCorrect
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked,
                                size: 16,
                                color: isCorrect
                                    ? AppColors.present
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${String.fromCharCode(65 + opt.key)}) ${opt.value}',
                                  style: TextStyle(
                                    fontWeight: isCorrect
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ] else if (_showAnswerKey) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Answer: ${q.correctAnswerText}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.present,
                        ),
                      ),
                    ],
                    if (_showAnswerKey && q.explanation.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Explanation: ${q.explanation}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: AppSpacing.md),

          // Save & Attach to Class
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Save to My Teaching Library',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                classesAsync.when(
                  data: (classes) => DropdownButtonFormField<String?>(
                    initialValue: _selectedClassId,
                    decoration: const InputDecoration(
                      labelText: 'Attach to Class (Optional)',
                      prefixIcon: Icon(Icons.class_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('No specific class'),
                      ),
                      ...classes.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedClassId = v),
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: isSaved ? 'Update Saved Quiz' : 'Save Quiz to Library',
                  icon: isSaved ? Icons.check_rounded : Icons.bookmark_add_outlined,
                  isLoading: state.isSaving,
                  onPressed: _saveQuiz,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
