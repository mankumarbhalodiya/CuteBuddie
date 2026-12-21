import 'package:flutter/material.dart';
import '../../models/skill_track_option.dart';
import '../../services/course_tracking_service.dart';
import '../../services/skill_track_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class TrackRoadmapDetailScreen extends StatefulWidget {
  final SkillTrackOption track;
  final String parentSkillTitle;

  const TrackRoadmapDetailScreen({
    super.key,
    required this.track,
    required this.parentSkillTitle,
  });

  @override
  State<TrackRoadmapDetailScreen> createState() => _TrackRoadmapDetailScreenState();
}

class _TrackRoadmapDetailScreenState extends State<TrackRoadmapDetailScreen> {
  // Track which topic nodes are expanded
  final Set<String> _expandedNodeTitles = {};

  @override
  void initState() {
    super.initState();
    // Default expand the first stage's nodes for immediate visual preview
    if (widget.track.stages.isNotEmpty && widget.track.stages.first.nodes.isNotEmpty) {
      _expandedNodeTitles.add(widget.track.stages.first.nodes.first.title);
    }
  }

  void _toggleNode(String title) {
    setState(() {
      if (_expandedNodeTitles.contains(title)) {
        _expandedNodeTitles.remove(title);
      } else {
        _expandedNodeTitles.add(title);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.track;

    return ValueListenableBuilder(
      valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
      builder: (context, _, _) {
        final isEnrolled = CourseTrackingService.instance.isEnrolled(track.title);

        return Scaffold(
          backgroundColor: AppTheme.backgroundLight,
          appBar: AppBar(
            title: Text(track.title),
            centerTitle: true,
          ),
          body: AmbientBackground(
            child: SafeArea(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  // Top Overview Card (roadmap.sh style)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(track.icon, color: AppTheme.matchaBrew, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          track.badge.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.matchaBrew,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.alt_route_rounded, size: 11, color: Colors.amber),
                                            SizedBox(width: 3),
                                            Text(
                                              'roadmap.sh style',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    track.title,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          track.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.inputFill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.timer_outlined, size: 16, color: AppTheme.textMuted),
                                  const SizedBox(width: 6),
                                  Text(
                                    track.estimatedDuration,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.work_outline_rounded, size: 16, color: AppTheme.textMuted),
                                  const SizedBox(width: 6),
                                  Text(
                                    track.targetRole,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Action Button: Enroll in this track
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (isEnrolled) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Already enrolled in ${track.title}! Check your Roadmap tab.'),
                                    backgroundColor: AppTheme.matchaBrew,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              } else {
                                SkillTrackService.instance.enrollInTrack(
                                  track: track,
                                  parentSkillTitle: widget.parentSkillTitle,
                                  onSuccess: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Enrolled in ${track.title}! Set as your active roadmap.'),
                                        backgroundColor: AppTheme.matchaBrew,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                );
                              }
                            },
                            icon: Icon(
                              isEnrolled ? Icons.check_circle_rounded : Icons.bookmark_add_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isEnrolled ? 'Active Enrolled Track ✓' : 'Enroll in this Specialization Track',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isEnrolled ? Colors.teal : AppTheme.matchaBrew,
                              foregroundColor: AppTheme.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Roadmap Title & Flowchart Header
                  Row(
                    children: [
                      const Icon(Icons.account_tree_rounded, size: 20, color: AppTheme.matchaBrew),
                      const SizedBox(width: 8),
                      const Text(
                        'Step-by-Step Curriculum (roadmap.sh)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${track.totalStages} Stages • ${track.totalNodes} Topics',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Stages & Topic Nodes Flow
                  ...List.generate(track.stages.length, (stageIdx) {
                    final stage = track.stages[stageIdx];
                    final isLastStage = stageIdx == track.stages.length - 1;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stage Header Banner
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.eclipse,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: AppTheme.matchaBrew,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${stage.stageNumber}',
                                  style: const TextStyle(
                                    color: AppTheme.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stage.title,
                                      style: const TextStyle(
                                        color: AppTheme.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      stage.description,
                                      style: TextStyle(
                                        color: AppTheme.white.withValues(alpha: 0.7),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  stage.estimatedDuration,
                                  style: const TextStyle(
                                    color: AppTheme.almond,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Topic Nodes under this stage
                        Padding(
                          padding: const EdgeInsets.only(left: 14),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Left Connector Line (roadmap.sh flowchart line)
                                Container(
                                  width: 2,
                                  color: AppTheme.matchaBrew.withValues(alpha: 0.35),
                                  margin: const EdgeInsets.only(right: 14),
                                ),
                                // Nodes List
                                Expanded(
                                  child: Column(
                                    children: stage.nodes.map((node) {
                                      final isExpanded = _expandedNodeTitles.contains(node.title);

                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        decoration: BoxDecoration(
                                          color: AppTheme.white,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: node.isRecommended
                                                ? AppTheme.matchaBrew.withValues(alpha: 0.3)
                                                : AppTheme.borderLight,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.matchaBrew.withValues(alpha: 0.03),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: InkWell(
                                          onTap: () => _toggleNode(node.title),
                                          borderRadius: BorderRadius.circular(14),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    // roadmap.sh tag badge: Recommended (Gold) vs Alternative (Purple)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: node.isRecommended
                                                            ? Colors.amber.withValues(alpha: 0.15)
                                                            : Colors.purple.withValues(alpha: 0.1),
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(
                                                          color: node.isRecommended
                                                              ? Colors.amber.shade700.withValues(alpha: 0.4)
                                                              : Colors.purple.withValues(alpha: 0.3),
                                                        ),
                                                      ),
                                                      child: Text(
                                                        node.isRecommended ? 'RECOMMENDED' : 'ALTERNATIVE',
                                                        style: TextStyle(
                                                          fontSize: 9,
                                                          fontWeight: FontWeight.w900,
                                                          color: node.isRecommended
                                                              ? Colors.amber.shade900
                                                              : Colors.purple.shade700,
                                                          letterSpacing: 0.4,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        node.title,
                                                        style: const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.bold,
                                                          color: AppTheme.textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                    Icon(
                                                      isExpanded
                                                          ? Icons.keyboard_arrow_up_rounded
                                                          : Icons.keyboard_arrow_down_rounded,
                                                      size: 20,
                                                      color: AppTheme.textMuted,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  node.description,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.textSecondary,
                                                    height: 1.4,
                                                  ),
                                                ),

                                                // Expanded Subtopics
                                                if (isExpanded && node.subtopics.isNotEmpty) ...[
                                                  const SizedBox(height: 12),
                                                  const Divider(height: 1),
                                                  const SizedBox(height: 10),
                                                  const Text(
                                                    'Key Concepts to Master:',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  ...node.subtopics.map((sub) {
                                                    return Padding(
                                                      padding: const EdgeInsets.only(bottom: 4),
                                                      child: Row(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          const Padding(
                                                            padding: EdgeInsets.only(top: 4),
                                                            child: Icon(
                                                              Icons.check_circle_outline_rounded,
                                                              size: 13,
                                                              color: AppTheme.matchaBrew,
                                                            ),
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Expanded(
                                                            child: Text(
                                                              sub,
                                                              style: const TextStyle(
                                                                fontSize: 12,
                                                                color: AppTheme.textSecondary,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  }),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isLastStage) const SizedBox(height: 12),
                      ],
                    );
                  }),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
