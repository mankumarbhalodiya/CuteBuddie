import 'package:flutter/material.dart';
import '../../models/language_resource.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../explore/explore_screen.dart';

class LanguageResourcesScreen extends StatefulWidget {
  final String? initialLanguage;

  const LanguageResourcesScreen({super.key, this.initialLanguage});

  @override
  State<LanguageResourcesScreen> createState() => _LanguageResourcesScreenState();
}

class _LanguageResourcesScreenState extends State<LanguageResourcesScreen> {
  String? _selectedLanguage;

  @override
  void initState() {
    super.initState();
    final unlocked = CourseTrackingService.instance.getUnlockedResourceLanguages();
    if (widget.initialLanguage != null &&
        unlocked.any((l) => l.toLowerCase() == widget.initialLanguage!.toLowerCase())) {
      _selectedLanguage = unlocked.firstWhere(
        (l) => l.toLowerCase() == widget.initialLanguage!.toLowerCase(),
      );
    } else if (unlocked.isNotEmpty) {
      _selectedLanguage = unlocked.first;
    }
  }

  void _showResourceDetails(BuildContext context, LanguageResource res) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(res.icon, color: AppTheme.matchaBrew, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          res.category,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          res.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                res.description,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.inputFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link_rounded, size: 18, color: AppTheme.matchaBrew),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        res.url,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.matchaBrew,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Opening ${res.title}...'),
                        backgroundColor: AppTheme.matchaBrew,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Open Resource'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.matchaBrew,
                    foregroundColor: AppTheme.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Language Resources'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder(
            valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, enrolled, _) {
              final unlockedLanguages = CourseTrackingService.instance.getUnlockedResourceLanguages();

              if (unlockedLanguages.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_clock_rounded,
                            size: 48,
                            color: AppTheme.matchaBrew,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'No Resources Unlocked Yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Language-specific resources unlock once you enroll in a roadmap or finish a diagnostic assessment for that language.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const ExploreScreen()),
                            );
                          },
                          icon: const Icon(Icons.explore_rounded, size: 18),
                          label: const Text('Explore Subjects'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.matchaBrew,
                            foregroundColor: AppTheme.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final activeLang = (_selectedLanguage != null && unlockedLanguages.contains(_selectedLanguage))
                  ? _selectedLanguage!
                  : unlockedLanguages.first;

              final resources = CourseTrackingService.instance.getResourcesForLanguage(activeLang);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Language Selection Tabs
                  if (unlockedLanguages.length > 1) ...[
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: unlockedLanguages.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final lang = unlockedLanguages[index];
                          final isSelected = lang == activeLang;
                          return ChoiceChip(
                            label: Text(
                              lang,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isSelected ? AppTheme.white : AppTheme.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppTheme.matchaBrew,
                            backgroundColor: AppTheme.white,
                            side: BorderSide(
                              color: isSelected ? AppTheme.matchaBrew : AppTheme.borderLight,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _selectedLanguage = lang;
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1, color: AppTheme.borderLight),
                  ],

                  // Header Information
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$activeLang Learning Materials',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${resources.length} verified references & tutorials unlocked',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle_rounded, size: 14, color: Colors.green),
                              SizedBox(width: 4),
                              Text(
                                'Unlocked',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Resources List
                  Expanded(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: resources.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final res = resources[index];
                        return Material(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () => _showResourceDetails(context, res),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.borderLight),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaBrew.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(res.icon, color: AppTheme.matchaBrew, size: 22),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.inputFill,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                res.category,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.textSecondary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                res.tag,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.matchaBrew,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          res.title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          res.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
