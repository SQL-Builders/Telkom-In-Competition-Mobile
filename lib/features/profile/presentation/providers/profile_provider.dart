import 'package:app/core/config/supabase_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfileData {
  const UserProfileData({
    required this.name,
    required this.email,
    required this.university,
    required this.major,
    required this.bio,
    required this.interests,
    required this.skills,
  });

  static const defaultName = 'Mahananta';
  static const defaultEmail = 'mahasiswa@telkomuniversity.ac.id';
  static const defaultUniversity = 'Telkom University';
  static const defaultMajor = 'Software Engineering';
  static const defaultBio =
      'Product design enthusiast and active competition participant.';
  static const defaultInterests = <String>[
    'UI/UX Design',
    'Data Science',
  ];
  static const defaultSkills = <String>[
    'Figma',
    'User Research',
    'Prototyping',
  ];

  final String name;
  final String email;
  final String university;
  final String major;
  final String bio;
  final List<String> interests;
  final List<String> skills;

  /// Combined tags displayed on the Profile screen's "Interests & skills" card.
  List<String> get combinedInterestsAndSkills => [
    ...interests,
    ...skills,
  ];

  UserProfileData copyWith({
    String? name,
    String? email,
    String? university,
    String? major,
    String? bio,
    List<String>? interests,
    List<String>? skills,
  }) {
    return UserProfileData(
      name: name ?? this.name,
      email: email ?? this.email,
      university: university ?? this.university,
      major: major ?? this.major,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      skills: skills ?? this.skills,
    );
  }
}

class ProfileController extends Notifier<UserProfileData> {
  @override
  UserProfileData build() {
    return _loadFromSupabase();
  }

  UserProfileData _loadFromSupabase() {
    final user = SupabaseConfig.isInitialized
        ? SupabaseConfig.client.auth.currentUser
        : null;
    final metadata = user?.userMetadata;

    return UserProfileData(
      name: _readString(metadata, 'full_name', UserProfileData.defaultName),
      email: (user?.email?.trim().isNotEmpty ?? false)
          ? user!.email!.trim()
          : UserProfileData.defaultEmail,
      university: _readString(
        metadata,
        'university',
        UserProfileData.defaultUniversity,
      ),
      major: _readString(metadata, 'major', UserProfileData.defaultMajor),
      bio: _readString(metadata, 'bio', UserProfileData.defaultBio),
      interests: _readStringList(
        metadata,
        'interests',
        UserProfileData.defaultInterests,
      ),
      skills: _readStringList(
        metadata,
        'skills',
        UserProfileData.defaultSkills,
      ),
    );
  }

  static String _readString(
    Map<String, dynamic>? metadata,
    String key,
    String fallback,
  ) {
    final value = metadata?[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return fallback;
  }

  static List<String> _readStringList(
    Map<String, dynamic>? metadata,
    String key,
    List<String> fallback,
  ) {
    final value = metadata?[key];
    if (value is List) {
      final parsed = value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
      if (parsed.isNotEmpty) {
        return parsed;
      }
    }
    return fallback;
  }

  void refresh() {
    state = _loadFromSupabase();
  }

  Future<void> updateProfile({
    required String name,
    required String university,
    required String major,
    required String bio,
  }) async {
    final trimmedName = name.trim();
    final trimmedUniversity = university.trim();
    final trimmedMajor = major.trim();
    final trimmedBio = bio.trim();

    if (SupabaseConfig.hasActiveSession) {
      await SupabaseConfig.client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': trimmedName,
            'university': trimmedUniversity,
            'major': trimmedMajor,
            'bio': trimmedBio,
          },
        ),
      );
    }

    state = state.copyWith(
      name: trimmedName.isEmpty ? state.name : trimmedName,
      university: trimmedUniversity.isEmpty
          ? state.university
          : trimmedUniversity,
      major: trimmedMajor.isEmpty ? state.major : trimmedMajor,
      bio: trimmedBio,
    );
  }

  Future<void> updateInterestsAndSkills({
    required List<String> interests,
    required List<String> skills,
  }) async {
    final cleanInterests = List<String>.unmodifiable(interests);
    final cleanSkills = List<String>.unmodifiable(skills);

    if (SupabaseConfig.hasActiveSession) {
      await SupabaseConfig.client.auth.updateUser(
        UserAttributes(
          data: {
            'interests': cleanInterests,
            'skills': cleanSkills,
          },
        ),
      );
    }

    state = state.copyWith(
      interests: cleanInterests,
      skills: cleanSkills,
    );
  }
}

final profileProvider = NotifierProvider<ProfileController, UserProfileData>(
  ProfileController.new,
);
