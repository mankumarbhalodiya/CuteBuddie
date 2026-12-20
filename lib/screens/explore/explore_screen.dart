import 'package:flutter/material.dart';
import '../../models/skill_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../assessment/skill_info_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  bool _isSearchActive = false;

  final List<String> _searchHistory = [
    'Flutter',
    'Full Stack',
    'DevOps',
    'AI Engineer',
    'Python',
  ];

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_searchFocusNode.hasFocus && !_isSearchActive) {
      setState(() {
        _isSearchActive = true;
      });
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _exitSearchMode() {
    setState(() {
      _isSearchActive = false;
      _searchQuery = '';
      _searchController.clear();
      _searchFocusNode.unfocus();
    });
  }

  void _onSearchSubmitted(String query) {
    final trimmed = query.trim();
    if (trimmed.isNotEmpty && !_searchHistory.contains(trimmed)) {
      setState(() {
        _searchHistory.insert(0, trimmed);
        if (_searchHistory.length > 8) {
          _searchHistory.removeLast();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText = isDark ? Colors.white70 : AppTheme.textSecondary;
    final borderCol = isDark ? Colors.white12 : AppTheme.borderLight;

    final allSkills = SkillRepository.categories.expand((c) => c.skills).toList();
    final query = _searchQuery.trim().toLowerCase();

    final filteredSkills = allSkills.where((skill) {
      if (query.isEmpty) return false;
      return skill.title.toLowerCase().contains(query) ||
          skill.category.toLowerCase().contains(query) ||
          skill.description.toLowerCase().contains(query) ||
          skill.keyCompetencies.any((c) => c.toLowerCase().contains(query));
    }).toList();

    final trendingSkills = allSkills.where((s) => [
      'Flutter Developer',
      'Python Developer',
      'Full Stack Developer',
      'AI Engineer',
      'DevOps Engineer',
      'Data Scientist',
    ].contains(s.title)).toList();

    return PopScope(
      canPop: !_isSearchActive,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isSearchActive) {
          _exitSearchMode();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AmbientBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title Section (hidden during active search)
                  if (!_isSearchActive) ...[
                    Text(
                      'Explore Roadmaps',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Search or select any career role or technology to start your guided learning journey.',
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryText,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ] else ...[
                    const SizedBox(height: 4),
                  ],

                  // Search Input Field + Visible Search Button (No filter button)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onTap: () {
                            if (!_isSearchActive) {
                              setState(() {
                                _isSearchActive = true;
                              });
                            }
                          },
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                              if (!_isSearchActive) _isSearchActive = true;
                            });
                          },
                          onSubmitted: _onSearchSubmitted,
                          decoration: InputDecoration(
                            hintText: 'Search skills, roadmaps, topics...',
                            prefixIcon: _isSearchActive
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      color: AppTheme.textPrimary,
                                    ),
                                    onPressed: _exitSearchMode,
                                  )
                                : const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 20),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (!_isSearchActive) {
                              setState(() {
                                _isSearchActive = true;
                              });
                              _searchFocusNode.requestFocus();
                            } else {
                              _onSearchSubmitted(_searchController.text);
                              _searchFocusNode.unfocus();
                            }
                          },
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text(
                            'Search',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.matchaBrew,
                            foregroundColor: AppTheme.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // CONDITIONAL CONTENT:
                  // 1) Search Mode with Query: Live Results
                  // 2) Search Mode without Query: Recent Searches & Trending Roadmaps
                  // 3) Normal Explore Mode: Categorized Roadmaps Overview
                  if (_isSearchActive) ...[
                    if (query.isNotEmpty) ...[
                      // Search Results Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Roadmaps (${filteredSkills.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                            child: const Text(
                              'Clear',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.matchaBrew,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (filteredSkills.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppTheme.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppTheme.borderLight),
                                  ),
                                  child: const Icon(
                                    Icons.search_off_rounded,
                                    size: 40,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No roadmaps found for "$_searchQuery"',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Try checking your spelling or search for another keyword.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredSkills.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final skill = filteredSkills[index];
                            return Material(
                              color: AppTheme.white,
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppTheme.borderLight),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.alt_route_rounded,
                                      color: AppTheme.matchaBrew,
                                    ),
                                  ),
                                  title: Text(
                                    skill.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: primaryText,
                                    ),
                                  ),
                                  subtitle: Text(
                                    skill.category,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryText,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppTheme.matchaBrew,
                                  ),
                                  onTap: () {
                                    _onSearchSubmitted(skill.title);
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => SkillInfoScreen(skill: skill),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                    ] else ...[
                      // RECENT SEARCHES
                      if (_searchHistory.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Recent Searches',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _searchHistory.clear();
                                });
                              },
                              child: const Text(
                                'Clear All',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _searchHistory.map((item) {
                            return ActionChip(
                              avatar: Icon(
                                Icons.history_rounded,
                                size: 14,
                                color: secondaryText,
                              ),
                              label: Text(item),
                              backgroundColor: cardBg,
                              elevation: 0,
                              side: BorderSide(color: borderCol),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                color: primaryText,
                              ),
                              onPressed: () {
                                _searchController.text = item;
                                setState(() {
                                  _searchQuery = item;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // TRENDING ROADMAPS
                      Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: Colors.deepOrangeAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Trending Roadmaps',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: trendingSkills.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final skill = trendingSkills[index];
                          return Material(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: borderCol),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.trending_up_rounded,
                                    color: AppTheme.matchaBrew,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  skill.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  skill.category,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.north_west_rounded,
                                    size: 18,
                                    color: AppTheme.textMuted,
                                  ),
                                  onPressed: () {
                                    _searchController.text = skill.title;
                                    setState(() {
                                      _searchQuery = skill.title;
                                    });
                                  },
                                ),
                                onTap: () {
                                  _onSearchSubmitted(skill.title);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SkillInfoScreen(skill: skill),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ] else ...[
                    // NORMAL EXPLORE VIEW
                    Text(
                      'All Roadmaps by Category',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 14),

                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: SkillRepository.categories.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 24),
                      itemBuilder: (context, index) {
                        final cat = SkillRepository.categories[index];
                        return _CategorySection(category: cat);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final SkillCategoryData category;

  const _CategorySection({required this.category});

  @override
  Widget build(BuildContext context) {
    final primaryText = Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category.title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: primaryText,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: category.skills.map((skill) {
            return _SkillChip(skill: skill);
          }).toList(),
        ),
      ],
    );
  }
}

class _SkillChip extends StatelessWidget {
  final SkillItem skill;

  const _SkillChip({required this.skill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final borderCol = isDark ? Colors.white12 : AppTheme.borderLight;
    final primaryText = theme.colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SkillInfoScreen(skill: skill),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderCol,
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            skill.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: primaryText,
            ),
          ),
        ),
      ),
    );
  }
}
