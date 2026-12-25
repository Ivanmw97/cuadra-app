import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/models/profile.dart';
import '../../providers/providers.dart';
import '../art/avatars.dart';
import 'widgets.dart';

// Foto, ilustración o iniciales, en ese orden de prioridad, como en la web.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.name, this.size = 40, this.colorIndex = 0, this.photo, this.avatarId});

  final String name;
  final double size;
  final int colorIndex;
  final String? photo;
  final String? avatarId;

  static MemoryImage? _decode(String? dataUrl) {
    if (dataUrl == null) return null;
    final comma = dataUrl.indexOf(',');
    if (!dataUrl.startsWith('data:') || comma < 0) return null;
    try {
      return MemoryImage(base64Decode(dataUrl.substring(comma + 1)));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _decode(photo);
    if (image != null) {
      return ClipOval(
        child: Image(image: image, width: size, height: size, fit: BoxFit.cover),
      );
    }
    final art = avatarById(avatarId);
    if (art != null) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipOval(
          child: SvgPicture.string(avatarSvg(art), width: size, height: size),
        ),
      );
    }
    return UserAvatar(name: name, size: size, colorIndex: colorIndex);
  }

  factory ProfileAvatar.fromProfile(ProfileData? profile, String name, {double size = 40}) => ProfileAvatar(
    name: name,
    size: size,
    colorIndex: profile?.avatarColor ?? 0,
    photo: profile?.avatarPhoto,
    avatarId: profile?.avatarId,
  );
}

// El avatar del usuario con sesión.
class MyAvatar extends ConsumerWidget {
  const MyAvatar({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ProfileAvatar.fromProfile(ref.watch(profileProvider).value, ref.watch(displayNameProvider), size: size);
}
