import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';
import 'package:slkc_app/features/teaching_tools/presentation/providers/teaching_tools_provider.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/worksheet_result_screen.dart';

/// Form screen for generating an accessible, printable special-education Worksheet.
class WorksheetFormScreen extends ConsumerStatefulWidget {
  const WorksheetFormScreen({super.key});

  @override
  ConsumerState<WorksheetFormScreen> createState() =>
      _WorksheetFormScreenState();
}

class _WorksheetFormScreenState extends ConsumerState<WorksheetFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _topicCtrl = TextEditingController();
  String _selectedSubject = 'Mathematics';
  String _selectedGrade = 'Grade 1';
  int _numberOfQuestions = 5;
  String _difficulty = 'easy';
  String _selectedLanguage = 'English';
  bool _isLargePrint = true;
  bool _includePictureBoxes = false;

  final Set<String> _selectedQuestionTypes = {
    WorksheetQuestionTypes.fillInTheBlanks,
    WorksheetQuestionTypes.circleOrTick,
  };
  final Set<String> _selectedNeeds = {LearnerNeeds.mixedAbility};

  static const List<String> _subjects = [
    'Mathematics',
    'Science / EVS',
    'Language & Literacy',
    'Life Skills & Hygiene',
    'Social & Emotional Skills',
    'Art, Music & Sensory',
  ];

  static const List<String> _grades = [
    'Pre-Primary / Early Childhood',
    'Grade 1',
    'Grade 2',
    'Grade 3',
    'Grade 4',
    'Grade 5',
    'Middle School (6-8)',
  ];

  static const List<String> _languages = [
    'English',
    'Hindi',
    'Kannada',
  ];

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_selectedQuestionTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one question type.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final notifier = ref.read(worksheetProvider.notifier);
    await notifier.generate(
      subject: _selectedSubject,
      topic: _topicCtrl.text.trim(),
      grade: _selectedGrade,
      numberOfQuestions: _numberOfQuestions,
      questionTypes: _selectedQuestionTypes.toList(),
      difficulty: _difficulty,
      language: _selectedLanguage,
      learnerNeeds: _selectedNeeds.toList(),
      isLargePrint: _isLargePrint,
      includePictureBoxes: _includePictureBoxes,
    );

    final state = ref.read(worksheetProvider);
    if (!mounted) return;

    if (state.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (state.worksheet != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorksheetResultScreen(worksheet: state.worksheet!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGenerating = ref.watch(worksheetProvider).isGenerating;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Accessible Worksheet'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      body: isGenerating
          ? _buildGeneratingState(theme)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // Topic Input
                  TextFormField(
                    controller: _topicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Worksheet Topic *',
                      hintText: 'e.g. Identifying primary colors, Counting 1 to 10',
                      prefixIcon: Icon(Icons.assignment_outlined),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please enter a worksheet topic'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Subject Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject *',
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    items: _subjects
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSubject = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Grade Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGrade,
                    decoration: const InputDecoration(
                      labelText: 'Grade / Learning Level *',
                      prefixIcon: Icon(Icons.auto_stories_outlined),
                    ),
                    items: _grades
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGrade = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Number of Questions
                  Text(
                    'Number of Questions',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    children: [3, 5, 8, 10, 12].map((count) {
                      return ChoiceChip(
                        label: Text('$count questions'),
                        selected: _numberOfQuestions == count,
                        onSelected: (_) =>
                            setState(() => _numberOfQuestions = count),
                        selectedColor: theme.colorScheme.primaryContainer,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Question Types Multi-select
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question Types',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_selectedQuestionTypes.length} selected',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WorksheetQuestionTypes.all.map((typeKey) {
                      final label =
                          WorksheetQuestionTypes.labels[typeKey] ?? typeKey;
                      final selected = _selectedQuestionTypes.contains(typeKey);
                      return FilterChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedQuestionTypes.add(typeKey);
                            } else {
                              _selectedQuestionTypes.remove(typeKey);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Difficulty
                  Text(
                    'Difficulty Level',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    children: const [
                      ('easy', 'Easy / Foundational'),
                      ('medium', 'Medium'),
                      ('mixed', 'Mixed (Scaffolded)'),
                    ].map((entry) {
                      return ChoiceChip(
                        label: Text(entry.$2),
                        selected: _difficulty == entry.$1,
                        onSelected: (_) =>
                            setState(() => _difficulty = entry.$1),
                        selectedColor: theme.colorScheme.primaryContainer,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Language
                  Text(
                    'Worksheet Language',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    children: _languages.map((lang) {
                      return ChoiceChip(
                        label: Text(lang),
                        selected: _selectedLanguage == lang,
                        onSelected: (_) =>
                            setState(() => _selectedLanguage = lang),
                        selectedColor: theme.colorScheme.primaryContainer,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Accessibility Layout Options
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      side: BorderSide(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text(
                            'Large Print / Dyslexia-Friendly Layout',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Larger font size, generous spacing, and wide answer lines on A4.',
                          ),
                          secondary: const Icon(Icons.format_size_rounded),
                          value: _isLargePrint,
                          onChanged: (v) => setState(() => _isLargePrint = v),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            'Include Picture-Prompt Boxes',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Adds visual/sketch boxes next to questions for drawing or sticking visual cards.',
                          ),
                          secondary: const Icon(Icons.image_outlined),
                          value: _includePictureBoxes,
                          onChanged: (v) =>
                              setState(() => _includePictureBoxes = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Learner Needs
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Learner Needs & Accommodations',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_selectedNeeds.length} selected',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: LearnerNeeds.all.map((needKey) {
                      final label = LearnerNeeds.labels[needKey] ?? needKey;
                      final isSelected = _selectedNeeds.contains(needKey);
                      return FilterChip(
                        label: Text(label),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (needKey == LearnerNeeds.none) {
                              _selectedNeeds.clear();
                              if (selected) {
                                _selectedNeeds.add(LearnerNeeds.none);
                              }
                            } else {
                              _selectedNeeds.remove(LearnerNeeds.none);
                              if (selected) {
                                _selectedNeeds.add(needKey);
                              } else {
                                _selectedNeeds.remove(needKey);
                              }
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  PrimaryButton(
                    label: 'Generate Worksheet',
                    icon: Icons.auto_awesome_rounded,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
    );
  }

  Widget _buildGeneratingState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Building Accessible Worksheet…',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Creating clear, scaffolded questions with gentle phrasing and a separate teacher answer key.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
