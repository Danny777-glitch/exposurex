import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/votes_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar_actions.dart';
import '../widgets/user_avatar.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _updatingAvatar = false;

  Future<void> _openEditProfileSheet(Profile profile) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final nameCtrl = TextEditingController(text: profile.username);
    final bioCtrl = TextEditingController(text: profile.bio);
    bool saving = false;
    String? err;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'EDIT PROFILE',
                style: AppTheme.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 3,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'What do you shoot?',
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(
                  err!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final newName = nameCtrl.text.trim();
                        if (newName.length < 3) {
                          setSheetState(
                              () => err = 'Username must be 3+ characters');
                          return;
                        }
                        setSheetState(() {
                          saving = true;
                          err = null;
                        });
                        try {
                          final supabase = Supabase.instance.client;
                          try {
                            await supabase.from('profiles').update({
                              'username': newName,
                              'bio': bioCtrl.text.trim(),
                            }).eq('id', user.id);
                          } on PostgrestException catch (e) {
                            if (e.message.contains('bio')) {
                              await supabase.from('profiles').update({
                                'username': newName,
                              }).eq('id', user.id);
                            } else {
                              rethrow;
                            }
                          }
                          ref.invalidate(currentProfileProvider);
                          ref.invalidate(postsProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Profile updated')),
                            );
                          }
                        } catch (e) {
                          setSheetState(() {
                            saving = false;
                            err = e.toString();
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(String username) async {
    final cs = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(
          'You will be signed out of @$username on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign Out', style: TextStyle(color: cs.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await Supabase.instance.client.auth.signOut();
    ref.invalidate(currentProfileProvider);
    ref.invalidate(userVotesProvider);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final palette = ref.watch(themePaletteProvider);
    final isSingleCol = ref.watch(defaultFeedSingleColumnProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          if (profile != null) ...[
            const _SectionHeader(label: 'PROFILE'),
            const SizedBox(height: 8),
            _SectionCard(
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Stack(
                    children: [
                      UserAvatar(
                        avatarUrl: profile.avatarUrl,
                        username: profile.username,
                        radius: 24,
                      ),
                      if (_updatingAvatar)
                        const Positioned.fill(
                          child: CircleAvatar(
                            backgroundColor: Colors.black45,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: const Text(
                    'Profile Photo',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    sanitizeAvatarUrl(profile.avatarUrl).isEmpty
                        ? 'Using default silhouette'
                        : 'Tap to change or reset to default',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showAvatarActionSheet(
                    context: context,
                    ref: ref,
                    currentAvatarUrl: profile.avatarUrl,
                    onBusyChanged: (b) {
                      if (mounted) setState(() => _updatingAvatar = b);
                    },
                  ),
                ),
                Divider(height: 1, color: cs.outlineVariant),
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text(
                    'Username & Bio',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    profile.bio.isEmpty
                        ? '@${profile.username}'
                        : '@${profile.username} · ${profile.bio}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openEditProfileSheet(profile),
                ),
              ],
            ),
            const SizedBox(height: 22),
          ],

          const _SectionHeader(label: 'APPEARANCE'),
          const SizedBox(height: 8),
          _SectionCard(
            children: [
              SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                secondary: Icon(
                  isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                ),
                title: const Text(
                  'Darkroom Mode',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  isDark ? 'Dark gallery canvas' : 'Off-white editorial canvas',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
                value: isDark,
                onChanged: (v) =>
                    ref.read(themeModeProvider.notifier).setDarkMode(v),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THEME STYLE',
                      style: AppTheme.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _OptionPill(
                            label: 'Monochrome',
                            selected: palette == AppPalette.monochrome,
                            onTap: () => ref
                                .read(themePaletteProvider.notifier)
                                .setPalette(AppPalette.monochrome),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OptionPill(
                            label: 'Colorful',
                            selected: palette == AppPalette.colorful,
                            onTap: () => ref
                                .read(themePaletteProvider.notifier)
                                .setPalette(AppPalette.colorful),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DEFAULT FEED LAYOUT',
                      style: AppTheme.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _OptionPill(
                            label: '2-Column Grid',
                            selected: !isSingleCol,
                            onTap: () => ref
                                .read(defaultFeedSingleColumnProvider.notifier)
                                .setSingleColumn(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OptionPill(
                            label: 'Single Print',
                            selected: isSingleCol,
                            onTap: () => ref
                                .read(defaultFeedSingleColumnProvider.notifier)
                                .setSingleColumn(true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (profile != null) ...[
            const SizedBox(height: 22),
            const _SectionHeader(label: 'ACCOUNT'),
            const SizedBox(height: 8),
            _SectionCard(
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Icon(Icons.logout_rounded, color: cs.error),
                  title: Text(
                    'Sign Out',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: cs.error,
                    ),
                  ),
                  subtitle: Text(
                    'Signed in as @${profile.username}',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                  onTap: () => _confirmSignOut(profile.username),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTheme.mono(
        size: 11,
        weight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _OptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? cs.primary : cs.outline,
            width: 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? cs.onPrimary : cs.onSurface,
          ),
        ),
      ),
    );
  }
}
