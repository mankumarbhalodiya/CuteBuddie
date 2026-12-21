class UserProfile {
  final String username;
  final String email;
  final String bio;
  final String avatarUrl;
  final List<String> selectedSkills;
  final String activeRoadmap;

  const UserProfile({
    this.username = 'Cutebuddie Learner',
    this.email = 'learner@cutebuddie.dev',
    this.bio = 'Passionate developer learning new roadmaps daily.',
    this.avatarUrl = '',
    this.selectedSkills = const [],
    this.activeRoadmap = '',
  });

  UserProfile copyWith({
    String? username,
    String? email,
    String? bio,
    String? avatarUrl,
    List<String>? selectedSkills,
    String? activeRoadmap,
  }) {
    return UserProfile(
      username: username ?? this.username,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      selectedSkills: selectedSkills ?? this.selectedSkills,
      activeRoadmap: activeRoadmap ?? this.activeRoadmap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'bio': bio,
      'avatarUrl': avatarUrl,
      'selectedSkills': selectedSkills,
      'activeRoadmap': activeRoadmap,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      username: map['username'] as String? ?? 'Cutebuddie Learner',
      email: map['email'] as String? ?? 'learner@cutebuddie.dev',
      bio: map['bio'] as String? ?? 'Passionate developer learning new roadmaps daily.',
      avatarUrl: map['avatarUrl'] as String? ?? '',
      selectedSkills: List<String>.from(map['selectedSkills'] as List? ?? []),
      activeRoadmap: map['activeRoadmap'] as String? ?? '',
    );
  }
}
