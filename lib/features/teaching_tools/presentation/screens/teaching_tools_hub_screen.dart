import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/core/theme/app_theme.dart';
import 'package:slkc_app/core/widgets/app_card.dart';

/// Hub screen providing quick access to all AI Teaching Tools:
/// 1. Special-Education Lesson Plan Generator
/// 2. Accessible Worksheet Generator
/// 3. Classroom Quiz Generator
/// 4. My Teaching Library & Class Materials
class TeachingToolsHubScreen extends StatelessWidget {
  const TeachingToolsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final tools = [
      (
        title: 'Lesson Plan Generator',
        description:
            'Create timed instructional plans with built-in accommodations for autism, ADHD, sensory needs, and mixed-ability classrooms.',
        icon: Icons.menu_book_rounded,
        gradient: const [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
        route: AppConstants.pathLessonPlanGenerator,
        badgeText: 'Timed & Accommodated',
      ),
      (
        title: 'Accessible Worksheet Generator',
        description:
            'Interactive student practice & printable A4 worksheets with large print, fill-in-the-blanks, matching pairs, drawing canvas, and answer keys.',
        icon: Icons.assignment_outlined,
        gradient: const [Color(0xFF15803D), Color(0xFF22C55E)],
        route: AppConstants.pathWorksheetGenerator,
        badgeText: 'Interactive + A4 PDF',
      ),
      (
        title: 'Classroom Quiz Generator',
        description:
            'Generate calm, positive review quizzes with gentle explanations. Includes in-app classroom play mode with read-aloud scripts.',
        icon: Icons.quiz_outlined,
        gradient: const [Color(0xFF6D28D9), Color(0xFFA855F7)],
        route: AppConstants.pathQuizGenerator,
        badgeText: 'Print or Play In-App',
      ),
      (
        title: 'My Teaching Library',
        description:
            'Browse your saved lesson plans, worksheets, and quizzes. Attach materials to your classes or export them to PDF.',
        icon: Icons.folder_special_outlined,
        gradient: const [Color(0xFFC2410C), Color(0xFFF97316)],
        route: AppConstants.pathAiLibrary,
        badgeText: 'Saved Materials',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Teaching Studio',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              // Gradient Hero Banner
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1E3A8A),
                      Color(0xFF2563EB),
                      Color(0xFF0D9488),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Student Privacy & Safety Guarantee',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'No student names or personal data are ever sent to AI. Accommodations are educational suggestions designed to support inclusive classroom teaching.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              if (isWide)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                    mainAxisExtent: 190,
                  ),
                  itemCount: tools.length,
                  itemBuilder: (context, index) {
                    final t = tools[index];
                    return _buildToolCard(
                      context: context,
                      theme: theme,
                      title: t.title,
                      description: t.description,
                      icon: t.icon,
                      gradient: t.gradient,
                      route: t.route,
                      badgeText: t.badgeText,
                    );
                  },
                )
              else
                ...tools.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _buildToolCard(
                      context: context,
                      theme: theme,
                      title: t.title,
                      description: t.description,
                      icon: t.icon,
                      gradient: t.gradient,
                      route: t.route,
                      badgeText: t.badgeText,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildToolCard({
    required BuildContext context,
    required ThemeData theme,
    required String title,
    required String description,
    required IconData icon,
    required List<Color> gradient,
    required String route,
    required String badgeText,
  }) {
    final accentColor = gradient.first;

    return AppCard(
      onTap: () => context.push(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
