import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

final supabaseClientProvider = Provider((ref) => Supabase.instance.client);

final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return Supabase.instance.client.auth.currentUser;
});

final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final supabase = ref.watch(supabaseClientProvider);
  final existing = await supabase
      .from('profiles')
      .select()
      .eq('id', user.id)
      .maybeSingle();

  if (existing != null) {
    return Profile.fromJson(existing);
  }

  // Ensure a profile row exists for newly verified/legacy users so FK inserts succeed.
  final fallbackUsername = (user.userMetadata?['username']?.toString().trim().isNotEmpty ?? false)
      ? user.userMetadata!['username'].toString().trim()
      : (user.email?.split('@').first ?? 'user_${user.id.substring(0, 6)}');

  final inserted = await supabase
      .from('profiles')
      .upsert({
        'id': user.id,
        'username': fallbackUsername,
        'avatar_url': sanitizeAvatarUrl(user.userMetadata?['avatar_url']),
      })
      .select()
      .single();

  return Profile.fromJson(inserted);
});
