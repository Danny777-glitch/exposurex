import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../theme/app_theme.dart';

class UploadScreen extends ConsumerStatefulWidget {
  final VoidCallback? onSuccess;
  const UploadScreen({super.key, this.onSuccess});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _captionController = TextEditingController();
  final _cameraController = TextEditingController();
  String _selectedCategory = 'Street';
  File? _imageFile;
  bool _uploading = false;
  String? _error;

  static final _uploadCategories =
      Post.categories.where((c) => c != 'All').toList();

  @override
  void dispose() {
    _captionController.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 88,
      );
      if (picked != null && mounted) {
        setState(() {
          _imageFile = File(picked.path);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to select image: $e');
    }
  }

  Future<void> _upload() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      context.push('/auth');
      return;
    }

    if (_imageFile == null) {
      setState(() => _error = 'Select a photograph first.');
      return;
    }
    final caption = _captionController.text.trim();
    if (caption.isEmpty) {
      setState(() => _error = 'Add a caption for your photograph.');
      return;
    }

    setState(() {
      _uploading = true;
      _error = null;
    });

    try {
      final supabase = Supabase.instance.client;
      final profile = await ref.read(currentProfileProvider.future);
      final username =
          profile?.username ?? user.email?.split('@').first ?? 'Creator';

      final rawExt = _imageFile!.path.split('.').last.toLowerCase();
      final ext = (rawExt.isEmpty || rawExt.length > 5) ? 'jpg' : rawExt;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
      final storagePath = '${user.id}/$fileName';

      // 1. Upload image binary to public "photos" bucket (throw on failure)
      await supabase.storage.from('photos').upload(
            storagePath,
            _imageFile!,
            fileOptions: const FileOptions(upsert: false),
          );

      final imageUrl =
          supabase.storage.from('photos').getPublicUrl(storagePath);

      // 2. Insert post row and retrieve the real database record
      final payload = <String, dynamic>{
        'user_id': user.id,
        'image_url': imageUrl,
        'caption': caption,
        'category': _selectedCategory,
        'camera_meta': _cameraController.text.trim(),
        'username': username,
        'upvotes': 0,
      };

      Map<String, dynamic> insertedRow;
      try {
        insertedRow = await supabase
            .from('posts')
            .insert(payload)
            .select('*, profiles:user_id(username, avatar_url)')
            .single();
      } on PostgrestException catch (e) {
        // Fallback if optional v2 columns haven't been added via SQL yet
        if (e.message.contains('category') || e.message.contains('camera_meta')) {
          payload.remove('category');
          payload.remove('camera_meta');
          insertedRow = await supabase
              .from('posts')
              .insert(payload)
              .select('*, profiles:user_id(username, avatar_url)')
              .single();
        } else {
          rethrow;
        }
      }

      final createdPost = Post.fromJson(insertedRow);
      ref.read(postsProvider.notifier).addPost(createdPost);

      if (!mounted) return;
      setState(() {
        _imageFile = null;
        _captionController.clear();
        _cameraController.clear();
        _selectedCategory = 'Street';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photograph published to feed')),
      );

      if (widget.onSuccess != null) {
        widget.onSuccess!();
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString();
        setState(() {
          _error = msg.contains('SocketException') ||
                  msg.contains('Failed host lookup')
              ? 'Network/DNS error reaching Supabase. Set Android Private DNS to one.one.one.one and retry.'
              : 'Upload failed: $msg';
        });
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Publish Frame'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: cs.outlineVariant),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.outline),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 38, color: cs.onSurface),
                  const SizedBox(height: 12),
                  const Text(
                    'Sign in to upload',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create an account or sign in so your photographs are saved under your profile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: cs.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () => context.push('/auth'),
                    child: const Text('Sign In / Create Account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final hasFloatingNav = widget.onSuccess != null;
    final double barBottomPad = hasFloatingNav
        ? (bottomInset > 0 ? bottomInset + 8.0 : 16.0) + 64.0
        : (bottomInset > 0 ? bottomInset + 12.0 : 16.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Publish Frame'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image Frame Picker
                  Container(
                    height: 196,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.outline, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _imageFile != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(_imageFile!, fit: BoxFit.cover),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Material(
                                  color: cs.primary,
                                  borderRadius: BorderRadius.circular(100),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(100),
                                    onTap: _uploading
                                        ? null
                                        : () =>
                                            setState(() => _imageFile = null),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Icon(Icons.close_rounded,
                                          size: 18, color: cs.onPrimary),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  size: 36, color: cs.onSurfaceVariant),
                              const SizedBox(height: 8),
                              Text(
                                'SELECT A PHOTOGRAPH',
                                style: AppTheme.mono(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _uploading
                                        ? null
                                        : () => _pickImage(ImageSource.gallery),
                                    icon: const Icon(
                                        Icons.photo_library_outlined,
                                        size: 18),
                                    label: const Text('Gallery'),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: _uploading
                                        ? null
                                        : () => _pickImage(ImageSource.camera),
                                    icon: const Icon(Icons.camera_alt_outlined,
                                        size: 18),
                                    label: const Text('Camera'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 14),

                  // Category Pills
                  Text(
                    'CATEGORY',
                    style: AppTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _uploadCategories.map((cat) {
                      final active = cat == _selectedCategory;
                      return GestureDetector(
                        onTap: _uploading
                            ? null
                            : () => setState(() => _selectedCategory = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: active
                                ? cs.primary
                                : cs.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: active ? cs.primary : cs.outline,
                            ),
                          ),
                          child: Text(
                            cat.toUpperCase(),
                            style: AppTheme.mono(
                              size: 11,
                              weight: FontWeight.w600,
                              color: active ? cs.onPrimary : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Caption
                  Text(
                    'CAPTION',
                    style: AppTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _captionController,
                    enabled: !_uploading,
                    maxLines: 2,
                    maxLength: 220,
                    decoration: const InputDecoration(
                      hintText: 'Story behind this shot...',
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Optional Camera/EXIF note
                  Text(
                    'CAMERA / EXIF NOTE (OPTIONAL)',
                    style: AppTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _cameraController,
                    enabled: !_uploading,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      hintText: 'e.g. 35MM · f/1.8 · ISO 400',
                      counterText: '',
                    ),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cs.error),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(fontSize: 13, color: cs.error),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Pinned sticky Publish CTA bar above the floating nav capsule
          Container(
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant, width: 1)),
            ),
            padding: EdgeInsets.fromLTRB(16, 10, 16, barBottomPad),
            child: ElevatedButton(
              onPressed: _uploading ? null : _upload,
              child: _uploading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.onPrimary,
                      ),
                    )
                  : const Text('Publish Photograph'),
            ),
          ),
        ],
      ),
    );
  }
}
