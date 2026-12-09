import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/primary_button.dart';
import 'package:slkc_app/features/teaching_tools/presentation/providers/teaching_tools_provider.dart';
import 'package:slkc_app/features/teaching_tools/presentation/screens/quiz_result_screen.dart';

/// Form screen for generating a calm, positive Classroom Quiz.
class QuizFormScreen extends ConsumerStatefulWidget {
  const QuizFormScreen({super.key});

  @override
  ConsumerState<QuizFormScreen> createState() => _QuizFormScreenState();
}

class _QuizFormScreenState extends ConsumerState<QuizFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _topicCtrl = TextEditingController();

  String _selectedSubject = 'Mathematics';
  String _selectedGrade = 'Grade 1';
  int _numberOfQuestions = 5;
  String _difficulty = 'easy';
  String _selectedLanguage = 'English';
  bool _hasTimeLimit = false;
  int _timeLimitMinutes = 10;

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

    final notifier = ref.read(quizProvider.notifier);
    await notifier.generate(
      subject: _selectedSubject,
      topic: _topicCtrl.text.trim(),
      grade: _selectedGrade,
      numberOfQuestions: _numberOfQuestions,
      difficulty: _difficulty,
      language: _selectedLanguage,
      learnerNeeds: _selectedNeeds.toList(),
      timeLimitMinutes: _hasTimeLimit ? _timeLimitMinutes : null,
    );

    final state = ref.read(quizProvider);
    if (!mounted) return;

    if (state.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (state.quiz != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(quiz: state.quiz!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGenerating = ref.watch(quizProvider).isGenerating;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classroom Quiz Generator'),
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
                  TextFormField(
                    controller: _topicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Quiz Topic *',
                      hintText: 'e.g. Shapes around us, Healthy habits, Simple addition',
                      prefixIcon: Icon(Icons.quiz_outlined),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please enter a quiz topic'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      prefixIcon: Icon(Icons.subject_rounded),
                    ),
                    items: _subjects
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedSubject = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedGrade,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Grade / Level',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: _grades
                              .map((g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedGrade = v);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedLanguage,
                          decoration: const InputDecoration(
                            labelText: 'Language',
                            prefixIcon: Icon(Icons.translate_rounded),
                          ),
                          items: _languages
                              .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedLanguage = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Text(
                    'Number of Questions: $_numberOfQuestions',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Slider(
                    value: _numberOfQuestions.toDouble(),
                    min: 3,
                    max: 12,
                    divisions: 9,
                    label: '$_numberOfQuestions questions',
                    onChanged: (v) =>
                        setState(() => _numberOfQuestions = v.round()),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  Text(
                    'Difficulty Level',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'easy', label: Text('Easy')),
                      ButtonSegment(value: 'medium', label: Text('Medium')),
                      ButtonSegment(value: 'mixed', label: Text('Mixed')),
                    ],
                    selected: {_difficulty},
                    onSelectionChanged: (val) =>
                        setState(() => _difficulty = val.first),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Optional Gentle Timer'),
                    subtitle: Text(
                      _hasTimeLimit
                          ? '$_timeLimitMinutes minutes (for pacing only)'
                          : 'No time pressure (recommended for special education)',
                    ),
                    value: _hasTimeLimit,
                    onChanged: (v) => setState(() => _hasTimeLimit = v),
                  ),
                  if (_hasTimeLimit)
                    Slider(
                      value: _timeLimitMinutes.toDouble(),
                      min: 5,
                      max: 30,
                      divisions: 5,
                      label: '$_timeLimitMinutes min',
                      onChanged: (v) =>
                          setState(() => _timeLimitMinutes = v.round()),
                    ),
                  const SizedBox(height: AppSpacing.md),

                  Text(
                    'Learner Needs & Accommodations',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Questions will use gentle wording and supportive explanations.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: LearnerNeeds.all.map((need) {
                      final isSelected = _selectedNeeds.contains(need);
                      return FilterChip(
                        label: Text(LearnerNeeds.labels[need] ?? need),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              if (need == LearnerNeeds.none) {
                                _selectedNeeds.clear();
                              } else {
                                _selectedNeeds.remove(LearnerNeeds.none);
                              }
                              _selectedNeeds.add(need);
                            } else {
                              _selectedNeeds.remove(need);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  PrimaryButton(
                    label: 'Generate Classroom Quiz',
                    icon: Icons.auto_awesome_rounded,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
    );
  }

  Widget _buildGeneratingState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Crafting your classroom quiz...',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Creating clear questions, read-aloud scripts, and gentle learning explanations.',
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
