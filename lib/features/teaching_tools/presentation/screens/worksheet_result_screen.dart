import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/core/widgets/section_header.dart';
import 'package:slkc_app/features/attendance/presentation/providers/attendance_provider.dart';
import 'package:slkc_app/features/teaching_tools/data/services/worksheet_pdf_service.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';
import 'package:slkc_app/features/teaching_tools/presentation/providers/teaching_tools_provider.dart';
import 'package:slkc_app/features/teaching_tools/presentation/widgets/interactive_worksheet_view.dart';

/// Displays the generated Worksheet with:
/// - Interactive editing (edit, delete, reorder, regenerate single question)
/// - Printable A4 preview (Large Print & Picture Box toggles)
/// - Export / Print PDF with optional separate Answer Key page
/// - Save to My Library with optional class attachment
class WorksheetResultScreen extends ConsumerStatefulWidget {
  final WorksheetModel worksheet;

  const WorksheetResultScreen({super.key, required this.worksheet});

  @override
  ConsumerState<WorksheetResultScreen> createState() =>
      _WorksheetResultScreenState();
}

class _WorksheetResultScreenState extends ConsumerState<WorksheetResultScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _includeAnswerKeyInPdf = false;
  bool _showAnswersInEdit = false;
  bool _isExporting = false;
  String? _selectedClassId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _selectedClassId = widget.worksheet.classId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = ref.read(worksheetProvider).worksheet;
      if (current == null || current.title != widget.worksheet.title) {
        ref.read(worksheetProvider.notifier).setWorksheet(widget.worksheet);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _exportPdf({required bool shareOnly}) async {
    final ws = ref.read(worksheetProvider).worksheet ?? widget.worksheet;
    setState(() => _isExporting = true);
    try {
      if (shareOnly) {
        await WorksheetPdfService.shareWorksheet(
          ws,
          includeAnswerKey: _includeAnswerKeyInPdf,
        );
      } else {
        await WorksheetPdfService.printWorksheet(
          ws,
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

  Future<void> _saveWorksheet() async {
    final notifier = ref.read(worksheetProvider.notifier);
    final savedId = await notifier.save(classId: _selectedClassId);
    if (!mounted) return;

    final err = ref.read(worksheetProvider).errorMessage;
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
          content: Text('Worksheet saved to your library!'),
          backgroundColor: AppColors.present,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openHeaderEditDialog(WorksheetModel ws) {
    final titleCtrl = TextEditingController(text: ws.title);
    final instructionsCtrl = TextEditingController(text: ws.instructions);
    final notesCtrl = TextEditingController(text: ws.teacherNotes);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Worksheet Header'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Worksheet Title'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: instructionsCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Student Instructions'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Teacher Notes'),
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
              ref.read(worksheetProvider.notifier).updateWorksheet(
                    ws.copyWith(
                      title: titleCtrl.text.trim(),
                      instructions: instructionsCtrl.text.trim(),
                      teacherNotes: notesCtrl.text.trim(),
                    ),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _openQuestionEditDialog(
    int sectionIndex,
    int questionIndex,
    WorksheetQuestionModel q,
  ) {
    final promptCtrl = TextEditingController(text: q.prompt);
    final hintCtrl = TextEditingController(text: q.hint ?? '');
    final answerCtrl = TextEditingController(text: q.answer);
    final optionsCtrl = TextEditingController(text: q.options.join('\n'));
    int lines = q.answerSpaceLines;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Question ${q.questionNumber}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: promptCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Question Prompt'),
                ),
                const SizedBox(height: AppSpacing.md),
                if (q.options.isNotEmpty ||
                    q.type == WorksheetQuestionTypes.circleOrTick) ...[
                  TextField(
                    controller: optionsCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Choices (one per line)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                TextField(
                  controller: hintCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Gentle Hint (Optional)'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: answerCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Answer Key Text'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Text('Answer lines: '),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: lines.clamp(1, 5),
                      items: [1, 2, 3, 4, 5]
                          .map((n) =>
                              DropdownMenuItem(value: n, child: Text('$n')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => lines = v);
                      },
                    ),
                  ],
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
                final parsedOptions = optionsCtrl.text
                    .split('\n')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();

                ref.read(worksheetProvider.notifier).editQuestion(
                      sectionIndex,
                      questionIndex,
                      q.copyWith(
                        prompt: promptCtrl.text.trim(),
                        hint: hintCtrl.text.trim(),
                        answer: answerCtrl.text.trim(),
                        options: parsedOptions.isNotEmpty
                            ? parsedOptions
                            : q.options,
                        answerSpaceLines: lines,
                      ),
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Save Question'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(worksheetProvider);
    final ws = state.worksheet ?? widget.worksheet;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Worksheet Editor & Preview'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded),
            tooltip: 'Edit Title & Instructions',
            onPressed: () => _openHeaderEditDialog(ws),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Print / Export PDF',
            onPressed: _isExporting ? null : () => _exportPdf(shareOnly: false),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.onPrimary,
          unselectedLabelColor:
              theme.colorScheme.onPrimary.withValues(alpha: 0.72),
          indicatorColor: theme.colorScheme.onPrimary,
          tabs: const [
            Tab(icon: Icon(Icons.touch_app_outlined), text: 'Student Practice'),
            Tab(icon: Icon(Icons.edit_outlined), text: 'Edit Questions'),
            Tab(icon: Icon(Icons.preview_outlined), text: 'A4 Print Preview'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          InteractiveWorksheetView(worksheet: ws),
          _buildEditTab(context, ws, state),
          _buildA4PreviewTab(context, ws),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB 1: EDIT QUESTIONS, ATTACH CLASS & SAVE
  // ═════════════════════════════════════════════════════════════
  Widget _buildEditTab(
    BuildContext context,
    WorksheetModel ws,
    WorksheetState state,
  ) {
    final theme = Theme.of(context);
    final classesAsync = ref.watch(teacherClassesProvider);
    final isSaved = state.savedId != null;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // Mandatory AI Notice Banner
        _buildDisclaimerBanner(theme),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show Teacher Answer Key'),
          subtitle: const Text('Keep off when sharing screen with students'),
          value: _showAnswersInEdit,
          onChanged: (v) => setState(() => _showAnswersInEdit = v),
        ),
        const SizedBox(height: AppSpacing.sm),

        if (state.errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              state.errorMessage!,
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],

        // Header & Quick Layout Toggles
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ws.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${ws.subject} • ${ws.grade} • ${ws.totalQuestions} Questions • ${ws.language}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(ws.instructions, style: theme.textTheme.bodyMedium),
              const Divider(height: AppSpacing.lg),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Large Print / Dyslexia-Friendly'),
                value: ws.isLargePrintFriendly,
                onChanged: (val) => ref
                    .read(worksheetProvider.notifier)
                    .updateWorksheet(ws.copyWith(isLargePrintFriendly: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include Picture-Prompt Boxes'),
                value: ws.includePictureBoxes,
                onChanged: (val) => ref
                    .read(worksheetProvider.notifier)
                    .updateWorksheet(ws.copyWith(includePictureBoxes: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include Answer Key Page in PDF'),
                value: _includeAnswerKeyInPdf,
                onChanged: (val) =>
                    setState(() => _includeAnswerKeyInPdf = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Sections & Editable Questions
        for (int sIdx = 0; sIdx < ws.sections.length; sIdx++) ...[
          SectionHeader(
            title: ws.sections[sIdx].sectionTitle,
            subtitle: ws.sections[sIdx].instructions,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (int qIdx = 0; qIdx < ws.sections[sIdx].questions.length; qIdx++)
            _buildEditableQuestionCard(
              context,
              ws,
              sIdx,
              qIdx,
              ws.sections[sIdx].questions[qIdx],
              state.regeneratingQuestionNumber,
            ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Separate Answer Key Preview Card
        SectionHeader(
          title: 'Answer Key (${ws.answerKey.length})',
          subtitle: 'Prints on a separate page when enabled',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...ws.answerKey.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          'Q${entry.questionNumber}.',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.answer),
                            if (entry.explanation != null &&
                                entry.explanation!.isNotEmpty)
                              Text(
                                entry.explanation!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (ws.teacherNotes.isNotEmpty) ...[
                const Divider(),
                Text(
                  'Teacher Notes: ${ws.teacherNotes}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Class Attachment Dropdown
        classesAsync.when(
          data: (classList) {
            if (classList.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedClassId,
                decoration: const InputDecoration(
                  labelText: 'Attach to Class (Optional)',
                  prefixIcon: Icon(Icons.class_outlined),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('No class assigned (Personal Library)'),
                  ),
                  ...classList.map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedClassId = val),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (err, stack) => const SizedBox.shrink(),
        ),

        // Export & Save Action Buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.print_outlined),
                label: Text(_isExporting ? 'Preparing…' : 'Print / PDF'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed:
                    _isExporting ? null : () => _exportPdf(shareOnly: false),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share PDF'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed:
                    _isExporting ? null : () => _exportPdf(shareOnly: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: isSaved ? 'Saved to Library ✓' : 'Save to My Library',
          icon: isSaved ? Icons.check_circle_rounded : Icons.bookmark_add_outlined,
          isLoading: state.isSaving,
          onPressed: state.isSaving ? null : _saveWorksheet,
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildEditableQuestionCard(
    BuildContext context,
    WorksheetModel ws,
    int sIdx,
    int qIdx,
    WorksheetQuestionModel q,
    int? regeneratingQNum,
  ) {
    final theme = Theme.of(context);
    final isRegenerating = regeneratingQNum == q.questionNumber;
    final sectionLength = ws.sections[sIdx].questions.length;
    final typeLabel = WorksheetQuestionTypes.labels[q.type] ?? q.type;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    typeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                const Spacer(),
                // Reorder Up / Down
                IconButton(
                  icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                  tooltip: 'Move Up',
                  onPressed: qIdx > 0 && !isRegenerating
                      ? () => ref
                          .read(worksheetProvider.notifier)
                          .moveQuestion(sIdx, qIdx, -1)
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                  tooltip: 'Move Down',
                  onPressed: qIdx < sectionLength - 1 && !isRegenerating
                      ? () => ref
                          .read(worksheetProvider.notifier)
                          .moveQuestion(sIdx, qIdx, 1)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (isRegenerating)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text('Regenerating question with AI…'),
                  ],
                ),
              )
            else ...[
              Text(
                q.prompt,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (q.options.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: q.options
                      .map((opt) => Chip(
                            label: Text(opt, style: const TextStyle(fontSize: 12)),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
              ],
              if (q.matchingPairs.isNotEmpty) ...[
                const SizedBox(height: 6),
                ...q.matchingPairs.map(
                  (p) => Text(
                    '• ${p.left}  ↔  ${p.right}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              if (q.hint != null && q.hint!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Hint: ${q.hint}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (_showAnswersInEdit) ...[
                const SizedBox(height: 6),
                Text(
                  'Answer: ${q.answer}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.present,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
            const Divider(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                  onPressed: isRegenerating
                      ? null
                      : () => _openQuestionEditDialog(sIdx, qIdx, q),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Regenerate'),
                  onPressed: isRegenerating
                      ? null
                      : () => ref
                          .read(worksheetProvider.notifier)
                          .regenerateQuestion(sIdx, qIdx),
                ),
                TextButton.icon(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: ws.totalQuestions > 1
                        ? theme.colorScheme.error
                        : Colors.grey,
                  ),
                  label: Text(
                    'Delete',
                    style: TextStyle(
                      color: ws.totalQuestions > 1
                          ? theme.colorScheme.error
                          : Colors.grey,
                    ),
                  ),
                  onPressed: ws.totalQuestions > 1 && !isRegenerating
                      ? () => ref
                          .read(worksheetProvider.notifier)
                          .deleteQuestion(sIdx, qIdx)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB 2: PRINTABLE A4 PREVIEW
  // ═════════════════════════════════════════════════════════════
  Widget _buildA4PreviewTab(BuildContext context, WorksheetModel ws) {
    final theme = Theme.of(context);
    final large = ws.isLargePrintFriendly;
    final double bodyFontSize = large ? 17.5 : 14;
    final double titleFontSize = large ? 24 : 20;
    final double spacing = large ? 22 : 14;
    final Color paperBg = large ? const Color(0xFFFFFDF7) : Colors.white;

    return Column(
      children: [
        // Top Print Controls Strip
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Large Print'),
                selected: ws.isLargePrintFriendly,
                onSelected: (v) => ref
                    .read(worksheetProvider.notifier)
                    .updateWorksheet(ws.copyWith(isLargePrintFriendly: v)),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Answer Key'),
                selected: _includeAnswerKeyInPdf,
                onSelected: (v) => setState(() => _includeAnswerKeyInPdf = v),
              ),
              const Spacer(),
              ElevatedButton.icon(
                icon: const Icon(Icons.print_rounded, size: 18),
                label: Text(_isExporting ? 'Exporting…' : 'Export PDF'),
                onPressed:
                    _isExporting ? null : () => _exportPdf(shareOnly: false),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    // Simulated A4 Student Sheet
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(large ? 28 : 22),
                      decoration: BoxDecoration(
                        color: paperBg,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.grey.shade300),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: DefaultTextStyle(
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: bodyFontSize,
                          height: large ? 1.55 : 1.35,
                          letterSpacing: large ? 0.4 : 0.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${ws.subject} • ${ws.grade}',
                                  style: TextStyle(
                                    fontSize: bodyFontSize - 2,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                Text(
                                  ws.isLargePrintFriendly
                                      ? 'Large Print Edition'
                                      : 'A4 Worksheet',
                                  style: TextStyle(
                                    fontSize: bodyFontSize - 2,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 18),
                            Text(
                              ws.title,
                              style: TextStyle(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A237E),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Student Name & Date Box
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade500),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Name: ____________________'),
                                  Text('Date: ____________'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Instructions Box
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F2FD),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                    color: const Color(0xFF90CAF9)),
                              ),
                              child: Text(ws.instructions),
                            ),
                            SizedBox(height: spacing),

                            // Sections & Questions
                            for (final section in ws.sections) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  section.sectionTitle,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: bodyFontSize + 1,
                                  ),
                                ),
                              ),
                              SizedBox(height: spacing * 0.7),
                              for (final q in section.questions) ...[
                                _buildA4PreviewQuestion(
                                  q,
                                  ws.includePictureBoxes,
                                  bodyFontSize,
                                  large,
                                ),
                                SizedBox(height: spacing),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Separate Answer Key Sheet Preview (when toggled ON)
                    if (_includeAnswerKeyInPdf && ws.answerKey.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(large ? 28 : 22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.green.shade300),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: DefaultTextStyle(
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: bodyFontSize - 1,
                            height: 1.4,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TEACHER ANSWER KEY (Separate Page)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: bodyFontSize,
                                  color: Colors.green.shade800,
                                ),
                              ),
                              const Divider(),
                              ...ws.answerKey.map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Question ${entry.questionNumber}: ${entry.answer}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildA4PreviewQuestion(
    WorksheetQuestionModel q,
    bool includePictureBoxes,
    double fontSize,
    bool large,
  ) {
    final needsLines = q.type == WorksheetQuestionTypes.shortAnswer ||
        q.type == WorksheetQuestionTypes.traceAndWrite ||
        (q.type == WorksheetQuestionTypes.fillInTheBlanks &&
            !q.prompt.contains('___'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${q.questionNumber}. ${q.prompt}',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize),
        ),
        if (q.hint != null && q.hint!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Hint: ${q.hint}',
            style: TextStyle(
              fontSize: fontSize - 2,
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade700,
            ),
          ),
        ],
        if (includePictureBoxes ||
            q.type == WorksheetQuestionTypes.drawingPrompt) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: q.type == WorksheetQuestionTypes.drawingPrompt ? 100 : 64,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade500),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              q.type == WorksheetQuestionTypes.drawingPrompt
                  ? 'Draw your picture here:'
                  : 'Picture Space',
              style: TextStyle(fontSize: fontSize - 3, color: Colors.grey),
            ),
          ),
        ],
        if (q.type == WorksheetQuestionTypes.trueFalse || q.options.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: (q.options.isNotEmpty
                    ? q.options
                    : const ['True', 'False'])
                .map(
                  (opt) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black87, width: 1.2),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(opt),
                    ],
                  ),
                )
                .toList(),
          ),
        ],
        if (q.matchingPairs.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...List.generate(q.matchingPairs.length, (i) {
            final letter = String.fromCharCode(65 + i);
            final rotatedIdx = (i + 1) % q.matchingPairs.length;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text('${i + 1}. ${q.matchingPairs[i].left}')),
                  const SizedBox(width: 36, child: Center(child: Text('___'))),
                  Expanded(
                    child: Text(
                        '$letter. ${q.matchingPairs[rotatedIdx].right}'),
                  ),
                ],
              ),
            );
          }),
        ],
        if (needsLines)
          for (int i = 0; i < q.answerSpaceLines.clamp(1, 5); i++)
            Container(
              height: large ? 32 : 24,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.black54, width: 0.9),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildDisclaimerBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome,
            color: theme.colorScheme.secondary,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'AI-generated worksheet. Please preview and edit before using in class.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
