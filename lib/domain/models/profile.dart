import 'entity.dart';

// Documento `users/{uid}`. Los nombres de campo son los de la web (snake_case).
class ProfileData {
  const ProfileData({
    this.email,
    this.firstName,
    this.lastName,
    this.alias,
    this.avatarId,
    this.avatarColor = 0,
    this.avatarPhoto,
    this.onboarded = false,
  });

  final String? email;
  final String? firstName;
  final String? lastName;
  final String? alias;
  final String? avatarId;
  final int avatarColor;
  // Foto en data URL, subida desde la web.
  final String? avatarPhoto;
  final bool onboarded;

  factory ProfileData.fromMap(Map<String, Object?> data) => ProfileData(
        email: readString(data['email']),
        firstName: readString(data['first_name']),
        lastName: readString(data['last_name']),
        alias: readString(data['alias']),
        avatarId: readString(data['avatar_id']),
        avatarColor: readInt(data['avatar_color']),
        avatarPhoto: readString(data['avatar_photo']),
        onboarded: data['onboarded'] == true,
      );

  String displayName(String? fallbackEmail) {
    final alias = this.alias?.trim();
    if (alias != null && alias.isNotEmpty) return alias;
    final full = [firstName, lastName].whereType<String>().join(' ').trim();
    if (full.isNotEmpty) return full;
    final mail = email ?? fallbackEmail;
    return mail != null && mail.contains('@') ? mail.split('@').first : 'Usuario';
  }
}
