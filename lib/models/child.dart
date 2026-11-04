import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/models/json.dart';

class Child {
  const Child({
    required this.id,
    required this.familyId,
    required this.displayName,
    required this.avatar,
    required this.interests,
    required this.goals,
    required this.version,
    this.birthYear,
    this.levelCode,
    this.boardCode,
    this.grade,
    this.pausedUntil,
  });

  final String id;
  final String familyId;
  final String displayName;
  final String avatar;
  final int? birthYear;
  final String? levelCode;

  /// The child's standard (board and class). LearnNest releases activities from the textbooks of this standard.
  final String? boardCode;
  final String? grade;

  /// Daily releases are paused up to and including this date (vacation).
  final DateTime? pausedUntil;
  final List<String> interests;
  final List<String> goals;
  final int version;

  bool get hasStandard => (boardCode ?? '').isNotEmpty && (grade ?? '').isNotEmpty;

  factory Child.fromJson(Map<String, dynamic> j) => Child(
        id: reqString(j, 'id'),
        familyId: reqString(j, 'family_id'),
        displayName: reqString(j, 'display_name'),
        avatar: optString(j, 'avatar') ?? 'star',
        birthYear: optInt(j, 'birth_year'),
        levelCode: optString(j, 'level_code'),
        boardCode: optString(j, 'board_code'),
        grade: optString(j, 'grade'),
        pausedUntil: optDate(j, 'paused_until'),
        interests: stringList(j, 'interests'),
        goals: stringList(j, 'goals'),
        version: optInt(j, 'version') ?? 1,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'family_id': familyId,
        'display_name': displayName,
        'avatar': avatar,
        'birth_year': birthYear,
        'level_code': levelCode,
        'board_code': boardCode,
        'grade': grade,
        'paused_until': pausedUntil == null ? null : formatApiDate(pausedUntil!),
        'interests': interests,
        'goals': goals,
        'version': version,
      };
}

/// What the add/edit form collects. Used for POST (create) and PATCH (with the last known version).
class ChildDraft {
  const ChildDraft({
    required this.displayName,
    required this.avatar,
    required this.interests,
    required this.goals,
    this.birthYear,
    this.levelCode,
    this.boardCode,
    this.grade,
  });

  final String displayName;
  final String avatar;
  final int? birthYear;
  final String? levelCode;
  final String? boardCode;
  final String? grade;
  final List<String> interests;
  final List<String> goals;

  Map<String, dynamic> toCreateJson() => <String, dynamic>{
        'display_name': displayName,
        'avatar': avatar,
        'birth_year': birthYear,
        'level_code': levelCode,
        if (boardCode != null) 'board_code': boardCode,
        if (grade != null) 'grade': grade,
        'interests': interests,
        'goals': goals,
      };

  /// An edit always sends the standard, so clearing the board or class in the form clears it on the server.
  Map<String, dynamic> toPatchJson(int version) => <String, dynamic>{
        ...toCreateJson(),
        'board_code': boardCode,
        'grade': grade,
        'version': version,
      };
}

/// Response of POST /children/{id}/sessions (child mode).
class ChildSessionGrant {
  const ChildSessionGrant({required this.childToken, required this.expiresAt, required this.child});

  final String childToken;
  final DateTime expiresAt;
  final Child child;

  factory ChildSessionGrant.fromJson(Map<String, dynamic> j) => ChildSessionGrant(
        childToken: reqString(j, 'child_token'),
        expiresAt: reqDateTime(j, 'expires_at'),
        child: Child.fromJson(asJsonMap(j['child'], 'child')),
      );
}
