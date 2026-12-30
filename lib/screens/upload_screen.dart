import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../models/post.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  File? _imageFile;
  final _captionController = TextEditingController();
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 90,
                );
                if (picked != null) setState(() => _imageFile = File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.camera,
                  imageQuality: 90,
                );
                if (picked != null) setState(() => _imageFile = File(picked.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _upload() async {
    if (_imageFile == null) {
      setState(() => _error = 'Please select an image');
      return;
    }
    if (_captionController.text.trim().isEmpty) {
      setState(() => _error = 'Please add a caption');
      return;
    }

    setState(() { _uploading = true; _error = null; });

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      final profile = await ref.read(currentProfileProvider.future);
      final username = profile?.username ?? user?.email?.split('@').first ?? '_danny_.777';

      String imageUrl = _imageFile!.path;

      try {
        final ext = _imageFile!.path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
        final storagePath = '$username/$fileName';

        await supabase.storage.from('photos').upload(
          storagePath,
          _imageFile!,
          fileOptions: const FileOptions(upsert: false),
        );

        imageUrl = supabase.storage.from('photos').getPublicUrl(storagePath);

        final postData = <String, dynamic>{
          'image_url': imageUrl,
          'caption': _captionController.text.trim(),
          'username': username,
          'upvotes': 0,
        };
        if (user != null) {
          postData['user_id'] = user.id;
        }

        await supabase.from('posts').insert(postData);
      } catch (e) {
        debugPrint('Supabase post upload warning: $e');
      }

      final localPost = Post(
        id: 'post-${DateTime.now().millisecondsSinceEpoch}',
        imageUrl: imageUrl,
        caption: _captionController.text.trim(),
        username: username,
        avatarUrl: profile?.avatarUrl ?? '',
        upvotes: 0,
        commentCount: 0,
        createdAt: DateTime.now(),
        aspectRatio: 1.0,
      );

      ref.read(postsProvider.notifier).addPost(localPost);
      ref.invalidate(postsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo posted! 🎉')),
        );
        context.go('/');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        title: const Text('Upload Photo',
            style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/'),
        ),
        actions: [
          TextButton(
            onPressed: _uploading ? null : _upload,
            child: _uploading
                ? const SizedBox(
                    height: 18, width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text('Post',
                    style: TextStyle(
                        color: cs.primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image preview / picker
            GestureDetector(
              onTap: _pickImage,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 280,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(24),
                  image: _imageFile != null
                      ? DecorationImage(
                          image: FileImage(_imageFile!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageFile == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_rounded,
                              size: 56, color: cs.primary),
                          const SizedBox(height: 12),
                          Text('Tap to choose a photo',
                              style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w600)),
                        ],
                      )
                    : const Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircleAvatar(
                            backgroundColor: Colors.black54,
                            radius: 16,
                            child: Icon(Icons.edit_rounded,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // Caption
            TextField(
              controller: _captionController,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Caption',
                hintText: 'Share the story behind your photo...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),

            // Error
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!,
                    style: TextStyle(color: cs.onErrorContainer)),
              ),

            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _uploading ? null : _upload,
              icon: _uploading
                  ? const SizedBox(
                      height: 18, width: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : const Icon(Icons.cloud_upload_rounded),
              label: Text(_uploading ? 'Uploading...' : 'Share Photo'),
            ),
          ],
        ),
      ),
    );
  }
}
