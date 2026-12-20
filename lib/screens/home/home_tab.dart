import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/learning_preferences.dart';
import '../../models/skill_data.dart';
import '../../models/user_profile.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/local_session_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/app_logo.dart';
import '../assessment/quiz_screen.dart';
import '../assessment/skill_info_screen.dart';
import '../settings/notification_settings_screen.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onNavigateToExplore;
  final VoidCallback onNavigateToRoadmap;

  const HomeTab({
    super.key,
    required this.onNavigateToExplore,
    required this.onNavigateToRoadmap,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _selectedSkillKey = 'Python';
  String _selectedCategory = 'All';

  static const List<String> _categories = ['All', 'Programming', 'Web', 'Data'];

  static const Map<String, List<String>> _domainQuickSkills = {
    'Software & Web': ['Python', 'Java', 'C++', 'JS'],
    'AI & Data Science': ['Python', 'Data', 'Gen AI', 'SQL'],
    'Mobile Apps': ['Flutter', 'Kotlin', 'Swift', 'Dart'],
    'Cloud & Security': ['Docker', 'AWS', 'Linux', 'Security'],
    'UI/UX & Product': ['UI/UX', 'Figma', 'CSS', 'Product'],
  };

  static const List<_PopularTrack> _allTracks = [
    _PopularTrack(
      displayName: 'Python',
      skillQuery: 'Python',
      subtitle: 'Most popular',
      lessonsLabel: '32 lessons',
      category: 'Programming',
      domain: 'Software & Web',
      icon: Icons.terminal_rounded,
      accent: AppTheme.matchaBrew,
    ),
    _PopularTrack(
      displayName: 'Java',
      skillQuery: 'Java',
      subtitle: 'Build apps',
      lessonsLabel: '28 lessons',
      category: 'Programming',
      domain: 'Software & Web',
      icon: Icons.coffee_rounded,
      accent: Colors.deepOrangeAccent,
    ),
    _PopularTrack(
      displayName: 'JavaScript',
      skillQuery: 'JavaScript',
      subtitle: 'Full-stack web',
      lessonsLabel: '30 lessons',
      category: 'Web',
      domain: 'Software & Web',
      icon: Icons.language_rounded,
      accent: Color(0xFFD97706),
    ),
    _PopularTrack(
      displayName: 'Data Science',
      skillQuery: 'Data Science',
      subtitle: 'ML & analytics',
      lessonsLabel: '26 lessons',
      category: 'Data',
      domain: 'AI & Data Science',
      icon: Icons.analytics_rounded,
      accent: Colors.teal,
    ),
    _PopularTrack(
      displayName: 'Generative AI',
      skillQuery: 'Generative AI',
      subtitle: 'LLMs & prompts',
      lessonsLabel: '22 lessons',
      category: 'Data',
      domain: 'AI & Data Science',
      icon: Icons.auto_awesome_rounded,
      accent: Colors.deepPurpleAccent,
    ),
    _PopularTrack(
      displayName: 'Flutter Developer',
      skillQuery: 'Flutter',
      subtitle: 'iOS & Android',
      lessonsLabel: '34 lessons',
      category: 'Programming',
      domain: 'Mobile Apps',
      icon: Icons.phone_android_rounded,
      accent: Colors.blueAccent,
    ),
    _PopularTrack(
      displayName: 'Cloud & DevOps',
      skillQuery: 'DevOps',
      subtitle: 'Docker & AWS',
      lessonsLabel: '24 lessons',
      category: 'Web',
      domain: 'Cloud & Security',
      icon: Icons.cloud_done_rounded,
      accent: Colors.indigo,
    ),
    _PopularTrack(
      displayName: 'UI/UX Design',
      skillQuery: 'UI/UX',
      subtitle: 'Figma & systems',
      lessonsLabel: '20 lessons',
      category: 'Web',
      domain: 'UI/UX & Product',
      icon: Icons.palette_outlined,
      accent: Colors.pinkAccent,
    ),
  ];

  List<String> _quickSkillsFor(String domain) {
    return _domainQuickSkills[domain] ?? _domainQuickSkills['Software & Web']!;
  }

  String _fullSkillTitle(String key) {
    switch (key) {
      case 'JS':
        return 'JavaScript';
      case 'Gen AI':
        return 'Generative AI';
      case 'Data':
        return 'Data Science';
      case 'Security':
        return 'Cybersecurity';
      case 'CSS':
        return 'Frontend Web';
      default:
        return key;
    }
  }

  SkillItem _resolveSkillItem(String key) {
    final full = _fullSkillTitle(key);
    final normalized = full.toLowerCase();
    final allSkills = SkillRepository.categories.expand((c) => c.skills).toList();
    for (final skill in allSkills) {
      if (skill.title.toLowerCase().contains(normalized)) {
        return skill;
      }
    }
    return SkillItem(
      title: full,
      category: LocalSessionService.instance.interestedDomain,
      description: 'Master $full from core fundamentals to real-world projects.',
      keyCompetencies: ['Core Concepts', 'Hands-on Practice', 'Projects', 'Best Practices'],
      careerOutlook: 'High demand across modern teams',
      averageSalary: '\$95,000 - \$135,000',
      assessmentQuestions: const [],
    );
  }

  Future<void> _startQuizForSelected(String effectiveKey) async {
    final skill = _resolveSkillItem(effectiveKey);
    final assessment = await AssessmentService.instance.getAssessmentAsync(
      skill.title,
      skill.category,
      questionCount: 15,
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(assessment: assessment),
      ),
    );
  }

  void _skipQuizAndStartRoadmap(String effectiveKey) {
    final skill = _resolveSkillItem(effectiveKey);
    CourseTrackingService.instance.enroll(skill.title);
    CourseTrackingService.instance.setActiveCourse(skill.title);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${skill.title} added to your Roadmap!'),
        backgroundColor: AppTheme.matchaBrew,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    widget.onNavigateToRoadmap();
  }

  String _firstName(UserProfile profile) {
    final raw = profile.username.trim();
    if (raw.isEmpty) return 'there';
    return raw.split(RegExp(r'\s+')).first;
  }

  String _roleTagOverride(String role, String defaultSubtitle) {
    if (role == 'Professor / Educator') return 'Teaching & research';
    if (role == 'Student') return 'Student favorite';
    return defaultSubtitle;
  }

  List<_PopularTrack> _orderedTracksFor(String domain) {
    final base = _selectedCategory == 'All'
        ? List<_PopularTrack>.from(_allTracks)
        : _allTracks.where((t) => t.category == _selectedCategory).toList();

    base.sort((a, b) {
      final aMatch = a.domain == domain ? 0 : 1;
      final bMatch = b.domain == domain ? 0 : 1;
      return aMatch.compareTo(bMatch);
    });
    return base.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText = isDark ? Colors.white70 : AppTheme.textSecondary;
    final borderCol = isDark ? Colors.white12 : AppTheme.borderLight;
    final chipFill = isDark ? Colors.white10 : AppTheme.inputFill;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<Map<String, String>>(
            valueListenable: LocalSessionService.instance.onboardingNotifier,
            builder: (context, onboarding, _) {
              final role = onboarding['role'] ?? 'Student';
              final domain = onboarding['domain'] ?? 'Software & Web';
              final quickSkills = _quickSkillsFor(domain);
              final effectiveSelected = quickSkills.contains(_selectedSkillKey)
                  ? _selectedSkillKey
                  : quickSkills.first;
              final filteredTracks = _orderedTracksFor(domain);
              final selectedDisplay = _fullSkillTitle(effectiveSelected);

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Top Bar: Logo + Bell
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AppLogo(size: 30, showText: true),
                        Material(
                          color: cardBg,
                          shape: const CircleBorder(),
                          elevation: 1,
                          shadowColor: Colors.black.withValues(alpha: 0.08),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const NotificationSettingsScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: borderCol),
                              ),
                              child: Icon(
                                Icons.notifications_none_rounded,
                                color: primaryText,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 2. Buddy Greeting with User Name, Role, Domain & Time
                    ValueListenableBuilder<UserProfile>(
                      valueListenable: SettingsService.instance.profileNotifier,
                      builder: (context, profile, _) {
                        final name = _firstName(profile);
                        return ValueListenableBuilder<LearningPreferences>(
                          valueListenable: SettingsService.instance.preferencesNotifier,
                          builder: (context, prefs, _) {
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    cardBg,
                                    AppTheme.almond.withValues(alpha: isDark ? 0.12 : 0.22),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: borderCol),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppTheme.almond.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: const Center(
                                      child: AppLogo(size: 28, showText: false),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Hey $name! 👋',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "I'm Buddy! Pick a skill and I'll build your learning path.",
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondaryText,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 14),

                    // Optional Quick Resume Strip if user already has an active roadmap
                    ValueListenableBuilder<List<EnrolledCourse>>(
                      valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                      builder: (context, _, _) {
                        final active = CourseTrackingService.instance.activeCourse;
                        if (active == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Material(
                            color: AppTheme.eclipse,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: widget.onNavigateToRoadmap,
                              borderRadius: BorderRadius.circular(14),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: AppTheme.almond,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Continue ${active.languageName} · ${active.progressPercentage}%',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.white,
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      'Resume →',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.almond,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // 3. Elevated Hero Card: What do you want to master?
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(22),
                        border:
                            Border.all(color: AppTheme.matchaBrew.withValues(alpha: 0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.matchaBrew.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.matchaBrew.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'FOR $role · $domain'.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppTheme.matchaBrew,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'What do you want to master?',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: quickSkills.map((lang) {
                              final selected = effectiveSelected == lang;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: lang == quickSkills.last ? 0 : 8,
                                  ),
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _selectedSkillKey = lang),
                                    borderRadius: BorderRadius.circular(12),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppTheme.matchaBrew
                                            : chipFill,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: selected
                                              ? AppTheme.matchaBrew
                                              : borderCol,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        lang,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? AppTheme.white
                                              : primaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () =>
                                  _startQuizForSelected(effectiveSelected),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.matchaBrew,
                                foregroundColor: AppTheme.white,
                                elevation: 2,
                                shadowColor:
                                    AppTheme.matchaBrew.withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Find my starting point',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.timer_outlined,
                                  size: 14, color: AppTheme.textSecondary),
                              SizedBox(width: 4),
                              Text(
                                '10 quick questions · ~5 min',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: TextButton(
                              onPressed: () =>
                                  _skipQuizAndStartRoadmap(effectiveSelected),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                'New to this? Skip the quiz →',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 4. Visual 3-Step Plan Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR PLAN IN 3 STEPS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(child: _StepPill(number: '1', label: 'Pick')),
                              Icon(Icons.chevron_right_rounded,
                                  size: 18, color: AppTheme.textMuted),
                              Expanded(child: _StepPill(number: '2', label: 'Quiz')),
                              Icon(Icons.chevron_right_rounded,
                                  size: 18, color: AppTheme.textMuted),
                              Expanded(
                                  child:
                                      _StepPill(number: '3', label: 'Your roadmap')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // 5. Recommended & Popular Header + See all
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SUGGESTED FOR $domain'.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: secondaryText,
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onNavigateToExplore,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text(
                            'See all →',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.matchaBrew,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Category Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _categories.map((cat) {
                          final selected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                              selectedColor: AppTheme.eclipse,
                              backgroundColor: cardBg,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? AppTheme.white
                                    : primaryText,
                              ),
                              side: BorderSide(
                                color: selected
                                    ? AppTheme.eclipse
                                    : borderCol,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 1-Column Stacked Domain-Prioritized Cards (4 in a line)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredTracks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final track = filteredTracks[index];
                        final isDomainMatch = track.domain == domain;
                        final badgeText = isDomainMatch
                            ? _roleTagOverride(role, track.subtitle)
                            : track.subtitle;
                        return Material(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.05),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              final skill = _resolveSkillItem(track.skillQuery);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SkillInfoScreen(skill: skill),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDomainMatch
                                      ? track.accent.withValues(alpha: 0.45)
                                      : borderCol,
                                  width: isDomainMatch ? 1.3 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color:
                                          track.accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      track.icon,
                                      size: 22,
                                      color: track.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                track.displayName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: primaryText,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isDomainMatch
                                                    ? track.accent
                                                        .withValues(alpha: 0.12)
                                                    : chipFill,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                badgeText,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDomainMatch
                                                      ? track.accent
                                                      : secondaryText,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.menu_book_rounded,
                                              size: 13,
                                              color: track.accent,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              '${track.lessonsLabel} · ${track.category}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: chipFill,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: primaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),

                    // 6. Social Proof & Sample Roadmap Banner
                    InkWell(
                      onTap: () {
                        final skill = _resolveSkillItem(effectiveSelected);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SkillInfoScreen(skill: skill),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.almond.withValues(alpha: isDark ? 0.16 : 0.35),
                              AppTheme.matchaBrew.withValues(alpha: 0.12),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '12,000+ learners started $selectedDisplay this month · See a sample roadmap →',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: primaryText,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  final String number;
  final String label;

  const _StepPill({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : AppTheme.inputFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppTheme.matchaBrew,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppTheme.white,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularTrack {
  final String displayName;
  final String skillQuery;
  final String subtitle;
  final String lessonsLabel;
  final String category;
  final String domain;
  final IconData icon;
  final Color accent;

  const _PopularTrack({
    required this.displayName,
    required this.skillQuery,
    required this.subtitle,
    required this.lessonsLabel,
    required this.category,
    required this.domain,
    required this.icon,
    required this.accent,
  });
}
