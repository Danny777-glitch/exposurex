import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import 'user_avatar.dart';

/// Opens a fullscreen zoomable preview of a user's avatar (or default silhouette).
Future<void> showAvatarPreview(
  BuildContext context, {
  required String avatarUrl,
  required String username,
}) {
  final cleanUrl = sanitizeAvatarUrl(avatarUrl);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (ctx) => GestureDetector(
      onTap: () => Navigator.pop(ctx),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 3.5,
              child: cleanUrl.isNotEmpty
                  ? ClipOval(
                      child: Image.network(
                        cleanUrl,
                        width: 260,
                        height: 260,
                        fit: BoxFit.cover,
                      ),
                    )
                  : UserAvatar(
                      avatarUrl: '',
                      username: username,
                      radius: 110,
                    ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Shared bottom sheet for changing or removing the signed-in user's avatar.
Future<void> showAvatarActionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String currentAvatarUrl,
  ValueChanged<bool>? onBusyChanged,
  VoidCallback? onUpdated,
}) async {
  final picker = ImagePicker();
  final messenger = ScaffoldMessenger.of(context);
  final hasCustomAvatar = sanitizeAvatarUrl(currentAvatarUrl).isNotEmpty;

  Future<void> pickAndUpload(ImageSource source) async {
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null) return;
    await _updateAvatar(
      messenger: messenger,
      ref: ref,
      file: File(picked.path),
      onBusyChanged: onBusyChanged,
      onUpdated: onUpdated,
    );
  }

  await showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from Gallery'),
            onTap: () async {
              Navigator.pop(ctx);
              await pickAndUpload(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a Photo'),
            onTap: () async {
              Navigator.pop(ctx);
              await pickAndUpload(ImageSource.camera);
            },
          ),
          if (hasCustomAvatar)
            ListTile(
              leading: Icon(
                Icons.person_off_outlined,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Use Default Avatar',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await _updateAvatar(
                  messenger: messenger,
                  ref: ref,
                  file: null,
                  onBusyChanged: onBusyChanged,
                  onUpdated: onUpdated,
                );
              },
            ),
        ],
      ),
    ),
  );
}

Future<void> _updateAvatar({
  required ScaffoldMessengerState messenger,
  required WidgetRef ref,
  required File? file,
  ValueChanged<bool>? onBusyChanged,
  VoidCallback? onUpdated,
}) async {
  onBusyChanged?.call(true);
  try {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    String newAvatarUrl = '';
    if (file != null) {
      final ext = file.path.split('.').last.toLowerCase();
      final storagePath =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await supabase.storage.from('avatars').upload(
            storagePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
      newAvatarUrl =
          supabase.storage.from('avatars').getPublicUrl(storagePath);
    }

    await supabase
        .from('profiles')
        .update({'avatar_url': newAvatarUrl}).eq('id', user.id);

    ref.invalidate(currentProfileProvider);
    ref.invalidate(postsProvider);
    onUpdated?.call();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          file != null
              ? 'Profile photo updated'
              : 'Reset to default profile icon',
        ),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Avatar update failed: $e')),
    );
  } finally {
    onBusyChanged?.call(false);
  }
}
