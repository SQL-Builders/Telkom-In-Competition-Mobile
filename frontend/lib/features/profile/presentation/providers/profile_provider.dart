import 'dart:async';
import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Increments whenever the active auth session changes (login, logout, expiry)
/// so user-scoped providers automatically rebuild and never leak stale state.
final authRevisionProvider = Provider<int>((ref) {
  final listenable = AuthSessionService.instance.authStateListenable;
  void onChanged() => ref.invalidateSelf();
  listenable.addListener(onChanged);
  ref.onDispose(() => listenable.removeListener(onChanged));
  return listenable.value;
});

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
    ref.watch(authRevisionProvider);
    final initial = _fromSession();
    if (AuthSessionService.instance.hasActiveSession) {
      unawaited(refreshFromBackend());
    }
    return initial;
  }

  UserProfileData _fromSession() {
    final session = AuthSessionService.instance.currentSession;
    return UserProfileData(
      name: (session?.fullName.trim().isNotEmpty ?? false)
          ? session!.fullName.trim()
          : UserProfileData.defaultName,
      email: (session?.email.trim().isNotEmpty ?? false)
          ? session!.email.trim()
          : UserProfileData.defaultEmail,
      university: UserProfileData.defaultUniversity,
      major: UserProfileData.defaultMajor,
      bio: UserProfileData.defaultBio,
      interests: UserProfileData.defaultInterests,
      skills: UserProfileData.defaultSkills,
    );
  }

  Future<void> refreshFromBackend() async {
    if (!AuthSessionService.instance.hasActiveSession) return;
    try {
      final response = await AuthSessionService.instance.authorizedRequest(
        method: 'GET',
        uri: ApiConfig.restUri('/profiles', {'select': '*', 'limit': '1'}),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) return;

      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.isEmpty) return;
      final row = decoded.first;
      if (row is! Map<String, dynamic>) return;

      state = UserProfileData(
        name: _readString(row, 'full_name', state.name),
        email: _readString(row, 'email', state.email),
        university: _readString(row, 'university', state.university),
        major: _readString(row, 'major', state.major),
        bio: _readString(row, 'bio', ''),
        interests: _readStringList(row, 'interests', state.interests),
        skills: _readStringList(row, 'skills', state.skills),
      );
    } catch (_) {
      // Keep session fallback state if backend is unreachable.
    }
  }

  static String _readString(
    Map<String, dynamic> map,
    String key,
    String fallback,
  ) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return fallback;
  }

  static List<String> _readStringList(
    Map<String, dynamic> map,
    String key,
    List<String> fallback,
  ) {
    final value = map[key];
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

    final userId = AuthSessionService.instance.currentUserId;
    if (AuthSessionService.instance.hasActiveSession && userId != null) {
      final response = await AuthSessionService.instance.authorizedRequest(
        method: 'PATCH',
        uri: ApiConfig.restUri('/profiles', {'user_id': 'eq.$userId'}),
        body: {
          'full_name': trimmedName,
          'university': trimmedUniversity,
          'major': trimmedMajor,
          'bio': trimmedBio,
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'Failed to update profile.',
          statusCode: response.statusCode,
        );
      }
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
    final cleanInterests = List<String>.unmodifiable(interests.take(20));
    final cleanSkills = List<String>.unmodifiable(skills.take(30));

    final userId = AuthSessionService.instance.currentUserId;
    if (AuthSessionService.instance.hasActiveSession && userId != null) {
      final response = await AuthSessionService.instance.authorizedRequest(
        method: 'PATCH',
        uri: ApiConfig.restUri('/profiles', {'user_id': 'eq.$userId'}),
        body: {
          'interests': cleanInterests,
          'skills': cleanSkills,
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'Failed to update interests and skills.',
          statusCode: response.statusCode,
        );
      }
    }

    state = state.copyWith(
      interests: cleanInterests,
      skills: cleanSkills,
    );
  }

  Future<void> completeOnboardingProfile({
    required String university,
    required String major,
    required String bio,
    required List<String> interests,
    required List<String> skills,
  }) async {
    final trimmedUni = university.trim().isEmpty
        ? UserProfileData.defaultUniversity
        : university.trim();
    final trimmedMajor = major.trim();
    final trimmedBio = bio.trim();
    final cleanInterests = List<String>.unmodifiable(interests.take(20));
    final cleanSkills = List<String>.unmodifiable(skills.take(30));

    final userId = AuthSessionService.instance.currentUserId;
    if (AuthSessionService.instance.hasActiveSession && userId != null) {
      final response = await AuthSessionService.instance.authorizedRequest(
        method: 'PATCH',
        uri: ApiConfig.restUri('/profiles', {'user_id': 'eq.$userId'}),
        body: {
          'university': trimmedUni,
          'major': trimmedMajor,
          'bio': trimmedBio,
          'interests': cleanInterests,
          'skills': cleanSkills,
          'profile_completed': true,
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'Failed to save profile.',
          statusCode: response.statusCode,
        );
      }
    }

    state = state.copyWith(
      university: trimmedUni,
      major: trimmedMajor.isEmpty ? state.major : trimmedMajor,
      bio: trimmedBio,
      interests: cleanInterests.isEmpty ? state.interests : cleanInterests,
      skills: cleanSkills.isEmpty ? state.skills : cleanSkills,
    );
    await AuthSessionService.instance.markProfileCompleted();
  }
}

final profileProvider = NotifierProvider<ProfileController, UserProfileData>(
  ProfileController.new,
);
