# ExposureX

A monochrome editorial photography community app built with **Flutter**, **Riverpod**, **GoRouter**, and **Supabase** — designed with zero UI color distraction so user photographs stand out.

## Features
- **Monochrome Editorial UI & Darkroom Mode:** Crisp grayscale cards, `Space Grotesk` + `JetBrains Mono` typography, floating capsule navigation pill (`Feed | Upload | Profile`), and persistent Light/Dark mode.
- **Masonry & Single-Column Feeds:** Toggle between a 2-column staggered masonry grid and a 1-column gallery print view, with category filters (`All`, `Street`, `Mono`, `Nature`, `Portrait`, `Architecture`), live search, pull-to-refresh, and pagination.
- **Real Upload Studio:** Gallery/camera picker, category pills, optional camera/EXIF note (`35MM · f/1.8`), and strict Supabase Storage + PostgreSQL persistence with clear error reporting.
- **Fullscreen Zoom & Threaded Critique:** Pinch-to-zoom darkroom viewer, upvote/downvote persistence, nested comment replies, and post deletion for owners.
- **Creator Profiles:** Custom avatars, editable bio and username, shot counters, and user photo grids.

## Tech Stack
- **Framework:** Flutter & Dart (`>=3.0.0 <4.0.0`)
- **State & Routing:** `flutter_riverpod`, `go_router`
- **Backend:** `supabase_flutter` (Auth, PostgreSQL, Storage)
- **UI & Media:** `google_fonts`, `flutter_staggered_grid_view`, `cached_network_image`, `shimmer`, `image_picker`, `timeago`
