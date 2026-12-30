# ExposureX

A cross-platform photography community app built with **Flutter**, **Riverpod**, **GoRouter**, and **Supabase**.

## Features
- **Masonry Photo Feed:** Infinite-scroll staggered grid with cached network images, shimmer loading placeholders, and tactile card animations.
- **Authentication & Profiles:** Email/password sign-up and sign-in via Supabase Auth, custom avatar uploads, and user profile feeds.
- **Photo Uploads:** Pick images from device storage/camera, add captions, upload to Supabase Storage (`photos` bucket), and publish directly to the live feed.
- **Voting & Threaded Comments:** Upvote/downvote posts backed by `post_votes` with optimistic UI updates, plus nested comment threads on post detail screens.
- **Light & Dark Themes:** Material 3 theming with persisted theme preference (`shared_preferences`).

## Tech Stack
- **Framework:** Flutter & Dart (`>=3.0.0 <4.0.0`)
- **State Management & Routing:** `flutter_riverpod`, `go_router`
- **Backend:** `supabase_flutter` (Auth, PostgreSQL, Storage)
- **UI & Media:** `google_fonts`, `flutter_staggered_grid_view`, `flutter_animate`, `cached_network_image`, `shimmer`, `image_picker`

## Getting Started
1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Configure your Supabase project URL and publishable key in `lib/main.dart`, and create the `profiles`, `posts`, `comments`, and `post_votes` tables along with `photos` and `avatars` public storage buckets.
3. Run the app:
   ```bash
   flutter run
   ```
