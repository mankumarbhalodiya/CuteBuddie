import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/learning_preferences.dart';
import '../../models/skill_data.dart';
import '../../models/user_profile.dart';
import '../../services/course_tracking_service.dart';
import '../../services/daily_practice_service.dart';
import '../../services/local_session_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/app_logo.dart';
import '../assessment/skill_info_screen.dart';
import '../settings/notification_settings_screen.dart';
import 'daily_questions_hub_screen.dart';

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
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    CourseTrackingService.instance.enrolledCoursesNotifier.addListener(_onCoursesChanged);
    _syncDailyPractice();
  }

  @override
  void dispose() {
    CourseTrackingService.instance.enrolledCoursesNotifier.removeListener(_onCoursesChanged);
    super.dispose();
  }

  void _onCoursesChanged() {
    _syncDailyPractice();
  }

  void _syncDailyPractice() {
    final courses = CourseTrackingService.instance.enrolledCoursesNotifier.value;
    DailyPracticeService.instance.syncForEnrolledCourses(courses);
  }

  static const List<String> _categories = ['All', 'Programming', 'Web', 'Data'];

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
      displayName: 'SQL',
      skillQuery: 'SQL',
      subtitle: 'Databases & queries',
      lessonsLabel: '26 lessons',
      category: 'Data',
      domain: 'AI & Data Science',
      icon: Icons.storage_rounded,
      accent: Colors.teal,
    ),
    _PopularTrack(
      displayName: 'Business Analytics',
      skillQuery: 'Business Analytics',
      subtitle: 'Data & insights',
      lessonsLabel: '24 lessons',
      category: 'Data',
      domain: 'AI & Data Science',
      icon: Icons.analytics_rounded,
      accent: Colors.deepPurpleAccent,
    ),
    _PopularTrack(
      displayName: 'Flutter Developer',
      skillQuery: 'Flutter Developer',
      subtitle: 'iOS & Android',
      lessonsLabel: '34 lessons',
      category: 'Programming',
      domain: 'Mobile Apps',
      icon: Icons.phone_android_rounded,
      accent: Colors.blueAccent,
    ),
    _PopularTrack(
      displayName: 'Cloud Computing',
      skillQuery: 'Cloud Computing',
      subtitle: 'Cloud & servers',
      lessonsLabel: '24 lessons',
      category: 'Web',
      domain: 'Cloud & Security',
      icon: Icons.cloud_done_rounded,
      accent: Colors.indigo,
    ),
    _PopularTrack(
      displayName: 'CSS',
      skillQuery: 'CSS',
      subtitle: 'Responsive UI',
      lessonsLabel: '20 lessons',
      category: 'Web',
      domain: 'UI/UX & Product',
      icon: Icons.palette_outlined,
      accent: Colors.pinkAccent,
    ),
  ];

  SkillItem _resolveSkillItem(String key) {
    final normalized = key.trim().toLowerCase();
    final allSkills = SkillRepository.categories.expand((c) => c.skills).toList();
    for (final skill in allSkills) {
      if (skill.title.toLowerCase().contains(normalized)) {
        return skill;
      }
    }
    return SkillItem(
      title: key,
      category: LocalSessionService.instance.interestedDomain,
      description: 'Master $key from core fundamentals to real-world projects.',
      keyCompetencies: ['Core Concepts', 'Hands-on Practice', 'Projects', 'Best Practices'],
      careerOutlook: 'High demand across modern teams',
      averageSalary: '\$95,000 - \$135,000',
      assessmentQuestions: const [],
    );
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
              final filteredTracks = _orderedTracksFor(domain);
              final selectedDisplay = filteredTracks.isNotEmpty
                  ? filteredTracks.first.displayName
                  : 'Python';
              const effectiveSelected = 'Python';

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Top Bar: Logo + Notification Bell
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

                    // Quick Resume Strip: picks the incomplete course nearest to 100%
                    ValueListenableBuilder<List<EnrolledCourse>>(
                      valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                      builder: (context, courses, _) {
                        final incomplete = courses
                            .where((c) => c.topicProgressPercentage < 100)
                            .toList();
                        if (incomplete.isEmpty) return const SizedBox.shrink();
                        incomplete.sort((a, b) => b.topicProgressPercentage
                            .compareTo(a.topicProgressPercentage));
                        final resumeCourse = incomplete.first;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Material(
                            color: primaryText,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: widget.onNavigateToRoadmap,
                              borderRadius: BorderRadius.circular(14),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: isDark ? AppTheme.matchaBrew : AppTheme.white,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Continue ${resumeCourse.languageName} · ${resumeCourse.topicProgressPercentage}%',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? AppTheme.matchaBrew : AppTheme.white,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Resume →',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? AppTheme.matchaBrew : AppTheme.white,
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

                    // 3. Daily Questions Card (or Empty State for New Users)
                    ValueListenableBuilder<List<EnrolledCourse>>(
                      valueListenable:
                          CourseTrackingService.instance.enrolledCoursesNotifier,
                      builder: (context, enrolledCourses, _) {
                        if (enrolledCourses.isEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: borderCol),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start Your Learning Journey',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: primaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Choose a subject that interests you and get a personalized roadmap to start learning step by step.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: secondaryText,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton.icon(
                                    onPressed: widget.onNavigateToExplore,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.colorScheme.primary,
                                      foregroundColor: theme.colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                        horizontal: 16,
                                      ),
                                    ),
                                    icon: const Icon(Icons.explore_rounded, size: 18),
                                    label: const Text(
                                      'Explore Subjects',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListenableBuilder(
                          listenable: DailyPracticeService.instance,
                          builder: (context, _) {
                            final dp = DailyPracticeService.instance;
                            final practices = dp.subjectPractices;
                            final totalDone = practices.fold<int>(
                              0,
                              (sum, s) => sum + s.attemptedCount,
                            );
                            final totalQs = practices.fold<int>(
                              0,
                              (sum, s) => sum + s.totalCount,
                            );

                            return Material(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(22),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const DailyQuestionsHubScreen(),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: borderCol),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppTheme.inputFillDark
                                                  : AppTheme.inputFill,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: borderCol),
                                            ),
                                            child: Text(
                                              '${enrolledCourses.length} ENROLLED · ${dp.currentStreak} DAY STREAK',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.7,
                                                color: primaryText,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '$totalDone/$totalQs today',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: secondaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Daily Questions',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: primaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Complete your daily questions and keep improving.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: secondaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 46,
                                        child: ElevatedButton.icon(
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const DailyQuestionsHubScreen(),
                                              ),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: theme.colorScheme.primary,
                                            foregroundColor: theme.colorScheme.onPrimary,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 16,
                                            ),
                                          ),
                                          icon: const Icon(Icons.quiz_rounded, size: 18),
                                          label: const Text(
                                            'Open Daily Questions',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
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
                          child: Text(
                            'See all →',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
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
                              selectedColor: primaryText,
                              backgroundColor: cardBg,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? (isDark ? AppTheme.matchaBrew : AppTheme.white)
                                    : primaryText,
                              ),
                              side: BorderSide(
                                color: selected
                                    ? primaryText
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
                                      ? primaryText.withValues(alpha: 0.4)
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
                                      color: chipFill,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: borderCol),
                                    ),
                                    child: Icon(
                                      track.icon,
                                      size: 22,
                                      color: primaryText,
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
                                                    ? primaryText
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
                                                      ? (isDark ? AppTheme.matchaBrew : AppTheme.white)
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
                          color: isDark ? AppTheme.inputFillDark : AppTheme.inputFill,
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
                                border: Border.all(color: borderCol),
                              ),
                              child: Icon(
                                Icons.star_rounded,
                                color: primaryText,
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
    final primaryText = theme.colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.inputFillDark : AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: primaryText,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.matchaBrew : AppTheme.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: primaryText,
              height: 1.2,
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

