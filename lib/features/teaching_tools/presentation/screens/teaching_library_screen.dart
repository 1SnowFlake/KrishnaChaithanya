import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';
import 'package:slkc_app/core/widgets/empty_state.dart';
import 'package:slkc_app/features/attendance/presentation/providers/attendance_provider.dart';
import 'package:slkc_app/features/teaching_tools/data/services/quiz_pdf_service.dart';
import 'package:slkc_app/features/teaching_tools/data/services/worksheet_pdf_service.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/ai_content_item_model.dart';
import 'package:slkc_app/features/teaching_tools/presentation/providers/teaching_tools_provider.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/lesson_plan_result_screen.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/quiz_play_screen.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/quiz_result_screen.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/worksheet_result_screen.dart';

/// Screen for browsing, filtering, exporting, attaching to classes,
/// and opening saved Lesson Plans, Worksheets, and Quizzes.
class TeachingLibraryScreen extends ConsumerStatefulWidget {
  const TeachingLibraryScreen({super.key});

  @override
  ConsumerState<TeachingLibraryScreen> createState() =>
      _TeachingLibraryScreenState();
}

class _TeachingLibraryScreenState extends ConsumerState<TeachingLibraryScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedTypeFilter; // null = All

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(teachingLibraryProvider.notifier).loadLibrary();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openItem(AiContentItemModel item) async {
    if (item.isLessonPlan) {
      final plan = item.toLessonPlan();
      ref.read(lessonPlanProvider.notifier).setPlan(plan);
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LessonPlanResultScreen(plan: plan)),
      );
    } else if (item.isWorksheet) {
      final ws = item.toWorksheet();
      ref.read(worksheetProvider.notifier).setWorksheet(ws);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorksheetResultScreen(worksheet: ws),
        ),
      );
    } else if (item.isQuiz) {
      final quiz = item.toQuiz();
      ref.read(quizProvider.notifier).setQuiz(quiz);
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => QuizResultScreen(quiz: quiz)),
      );
    }

    if (mounted) {
      ref.read(teachingLibraryProvider.notifier).loadLibrary();
    }
  }

  Future<void> _exportPdf(AiContentItemModel item) async {
    try {
      if (item.isWorksheet) {
        await WorksheetPdfService.printWorksheet(item.toWorksheet());
      } else if (item.isQuiz) {
        await QuizPdfService.printQuiz(item.toQuiz());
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
    }
  }

  Future<void> _showAttachClassDialog(AiContentItemModel item) async {
    final classes = ref.read(teacherClassesProvider).valueOrNull ?? [];
    String? chosenClassId = item.classId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Attach to Class'),
          content: DropdownButtonFormField<String?>(
            initialValue: chosenClassId,
            decoration: const InputDecoration(
              labelText: 'Select Class',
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
            onChanged: (v) => setDialogState(() => chosenClassId = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final ok = await ref
          .read(teachingLibraryProvider.notifier)
          .attachToClass(item.id, chosenClassId);
      if (mounted && ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class attachment updated.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(AiContentItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Material?'),
        content: Text('Remove "${item.title}" from your Teaching Library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(teachingLibraryProvider.notifier).deleteItem(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(teachingLibraryProvider);
    final classes = ref.watch(teacherClassesProvider).valueOrNull ?? [];
    final classMap = {for (final c in classes) c.id: c.name};

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = state.items.where((item) {
      if (_selectedTypeFilter != null && item.type != _selectedTypeFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay = '${item.title} ${item.subject} ${item.grade}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Teaching Library'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search saved plans, worksheets, quizzes...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', null),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Lesson Plans',
                        AppConstants.contentTypeLessonPlan,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Worksheets',
                        AppConstants.contentTypeWorksheet,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Quizzes',
                        AppConstants.contentTypeQuiz,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                state.errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ElevatedButton.icon(
                                onPressed: () => ref
                                    .read(teachingLibraryProvider.notifier)
                                    .loadLibrary(),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtered.isEmpty
                        ? RefreshIndicator(
                            onRefresh: () => ref
                                .read(teachingLibraryProvider.notifier)
                                .loadLibrary(),
                            child: ListView(
                              children: const [
                                SizedBox(height: 80),
                                EmptyState(
                                  icon: Icons.folder_open_rounded,
                                  title: 'No saved materials yet',
                                  message:
                                      'Generate a lesson plan, worksheet, or quiz and tap Save to build your library.',
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => ref
                                .read(teachingLibraryProvider.notifier)
                                .loadLibrary(),
                            child: ListView.builder(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                return _buildItemCard(theme, item, classMap);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? typeValue) {
    final selected = _selectedTypeFilter == typeValue;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedTypeFilter = typeValue),
    );
  }

  Widget _buildItemCard(
    ThemeData theme,
    AiContentItemModel item,
    Map<String, String> classMap,
  ) {
    final Color accent;
    final IconData icon;
    final String typeLabel;

    if (item.isLessonPlan) {
      accent = const Color(0xFF1565C0);
      icon = Icons.menu_book_rounded;
      typeLabel = 'Lesson Plan';
    } else if (item.isWorksheet) {
      accent = const Color(0xFF2E7D32);
      icon = Icons.assignment_outlined;
      typeLabel = 'Worksheet';
    } else {
      accent = const Color(0xFF6A1B9A);
      icon = Icons.quiz_outlined;
      typeLabel = 'Quiz';
    }

    final className = item.classId != null ? classMap[item.classId] : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        onTap: () => _openItem(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.subject} • ${item.grade} • ${item.language}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    typeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            if (className != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.class_outlined,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Attached to: $className',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              children: [
                TextButton.icon(
                  onPressed: () => _openItem(item),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open'),
                ),
                if (item.isQuiz)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizPlayScreen(quiz: item.toQuiz()),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: const Text('Play'),
                  ),
                if (item.isWorksheet || item.isQuiz)
                  TextButton.icon(
                    onPressed: () => _exportPdf(item),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('PDF'),
                  ),
                TextButton.icon(
                  onPressed: () => _showAttachClassDialog(item),
                  icon: const Icon(Icons.link_rounded, size: 16),
                  label: const Text('Class'),
                ),
                TextButton.icon(
                  onPressed: () => _confirmDelete(item),
                  icon: Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: theme.colorScheme.error,
                  ),
                  label: Text(
                    'Delete',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
