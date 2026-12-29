import 'package:flutter/material.dart';

import '../models/user_profile.dart';

/// Dialog **Edit Profile** — padanan form `profile/edit.blade.php`
/// (`PUT /api/profile`).
///
/// Mengembalikan field yang diisi (`name`, `username`, `bio`, `location`,
/// `profile_pic`, `header_pic`, `profile_pos`, `header_pos`, `is_anonymous`)
/// bila pengguna menekan **Simpan**, atau `null` bila dibatalkan / tidak valid.
/// Pemanggil yang menjalankan `PUT /api/profile` agar indikator loading dan
/// pesan hasilnya konsisten di tiap halaman.
Future<Map<String, dynamic>?> showEditProfileDialog(
  BuildContext context, {
  required GlowinUser user,
}) async {
  final nameController = TextEditingController(text: user.name);
  final usernameController = TextEditingController(text: user.username);
  final bioController = TextEditingController(text: user.bio ?? '');
  final locationController = TextEditingController(text: user.location ?? '');
  final profilePicController = TextEditingController(text: user.profilePic ?? '');
  final headerPicController = TextEditingController(text: user.headerPic ?? '');
  final profilePosController = TextEditingController(text: user.profilePos ?? '50% 50%');
  final headerPosController = TextEditingController(text: user.headerPos ?? '50% 50%');
  var isAnonymous = user.isAnonymous;

  final save = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Edit profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama')),
              const SizedBox(height: 8),
              TextField(controller: usernameController, decoration: const InputDecoration(labelText: 'Username')),
              const SizedBox(height: 8),
              TextField(controller: bioController, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(labelText: 'Bio')),
              const SizedBox(height: 8),
              TextField(controller: locationController, maxLength: 100, decoration: const InputDecoration(labelText: 'Lokasi')),
              const SizedBox(height: 8),
              TextField(controller: profilePicController, keyboardType: TextInputType.url, maxLength: 2048, decoration: const InputDecoration(labelText: 'URL foto profil')),
              const SizedBox(height: 8),
              TextField(controller: headerPicController, keyboardType: TextInputType.url, maxLength: 2048, decoration: const InputDecoration(labelText: 'URL header / cover')),
              const SizedBox(height: 8),
              TextField(controller: profilePosController, maxLength: 50, decoration: const InputDecoration(labelText: 'Posisi foto profil')),
              const SizedBox(height: 8),
              TextField(controller: headerPosController, maxLength: 50, decoration: const InputDecoration(labelText: 'Posisi header')),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Akun anonim'),
                value: isAnonymous,
                onChanged: (value) => setState(() => isAnonymous = value),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
        ],
      ),
    ),
  );

  final name = nameController.text.trim();
  final username = usernameController.text.trim();
  final bio = _optionalText(bioController);
  final location = _optionalText(locationController);
  final profilePic = _optionalText(profilePicController);
  final headerPic = _optionalText(headerPicController);
  final profilePos = _optionalText(profilePosController);
  final headerPos = _optionalText(headerPosController);
  _disposeAll([
    nameController,
    usernameController,
    bioController,
    locationController,
    profilePicController,
    headerPicController,
    profilePosController,
    headerPosController,
  ]);

  if (save != true) return null;
  if (name.isEmpty || username.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan username wajib diisi.')),
      );
    }
    return null;
  }

  return {
    'name': name,
    'username': username,
    'bio': bio,
    'location': location,
    'profile_pic': profilePic,
    'header_pic': headerPic,
    'profile_pos': profilePos,
    'header_pos': headerPos,
    'is_anonymous': isAnonymous,
  };
}

String? _optionalText(TextEditingController controller) {
  final text = controller.text.trim();
  return text.isEmpty ? null : text;
}

void _disposeAll(List<TextEditingController> controllers) {
  for (final controller in controllers) {
    controller.dispose();
  }
}