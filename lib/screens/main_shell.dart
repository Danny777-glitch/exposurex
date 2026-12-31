import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../widgets/floating_pill_nav.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'upload_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final username = profileAsync.valueOrNull?.username ??
        user?.email?.split('@').first;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _tabIndex,
            children: [
              HomeScreen(
                onTapUpload: () => setState(() => _tabIndex = 1),
              ),
              UploadScreen(
                onSuccess: () => setState(() => _tabIndex = 0),
              ),
              if (user != null && username != null)
                ProfileScreen(
                  key: ValueKey('own-profile-$username'),
                  username: username,
                  embedded: true,
                )
              else
                _GuestProfileTab(
                  onSignIn: () => context.push('/auth'),
                ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingPillNav(
              currentIndex: _tabIndex,
              onSelect: (index) => setState(() => _tabIndex = index),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestProfileTab extends StatelessWidget {
  final VoidCallback onSignIn;
  const _GuestProfileTab({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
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
                Icon(Icons.person_outline_rounded,
                    size: 40, color: cs.onSurface),
                const SizedBox(height: 12),
                const Text(
                  'Your ExposureX Profile',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to manage your bio, avatar, and published photographs.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: cs.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: onSignIn,
                  child: const Text('Sign In / Create Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
