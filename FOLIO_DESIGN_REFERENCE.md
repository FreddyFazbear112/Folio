# Folio — Original November 22 Design Reference

This document records the approved visual target from the original image in the user's ChatGPT Library:
**“Folio: A Luxurious Reading App Showcase.png”** (created November 22, 2026).

This is a restoration brief, not permission to invent a new visual identity. When implementation details conflict with this reference, preserve existing app functionality while bringing presentation back toward this reference.

## Shared visual language

- Near-black espresso and deep walnut backgrounds, with warm photographic library imagery where shown.
- Restrained antique-gold / brass accents; warm ivory and cream text.
- Elegant, readable serif display typography paired with quiet, compact supporting text.
- Soft warm lighting, subtle shadows, thin warm borders, rounded dark cards.
- iPhone-native proportions, safe areas, clear hierarchy, compact bottom navigation.
- Avoid generic neon gradients, bright saturated colors, placeholder artwork, oversized empty cards, and unrelated dashboard styling.
- Use real book covers and actual user/library data wherever available. Never hard-code the sample Dune collection as the user's books.

## The eight approved screens

### 1. Home
- Atmospheric, dark library/bookshelf background with a warm lamp glow.
- “Folio” wordmark at upper left and a small profile icon at upper right.
- Large serif greeting (“Good evening, Reader 👋”).
- Prominent Continue Reading card with a real cover thumbnail, title, author, progress/time-left metadata, and round gold play control.
- “Your Library” heading with “See all”; three compact tiles for All Books, Favorites, Recently Read, each with icon and count.
- “Recently Added” horizontal strip of real cover thumbnails and concise title/author labels.
- Five-item bottom navigation: Home, Library, Discover, Stats, More.

### 2. Library
- Atmospheric dark library backdrop.
- “Library” serif heading, rounded search field, and compact format filters: All, EPUB, PDF, TXT.
- Vertical book list with cover thumbnail, title, author, reading progress/time remaining or completion status, and trailing overflow menu.
- Keep rows compact and editorial; do not turn the list into oversized dashboard cards.
- Same five-item bottom navigation, Library selected.

### 3. Book Details
- Back-to-Library affordance and share action.
- Large centered cover artwork against a warm, softly lit dark background.
- Title and author in elegant serif typography; rating/review metadata when genuinely available.
- Clear reading progress bar and percentage.
- Short synopsis and genre chips.
- Wide warm-gold primary Continue Reading action and a restrained outlined secondary View Details action.

### 4. Reading Experience
- This is a physical-looking open hardcover book on a dark walnut desk, not a flat PDF page inside a generic black screen.
- Warm cream paper, visible page block and binding/gutter, softly curved pages, realistic shadows and warm lamp lighting.
- Actual imported PDF/EPUB page content must be rendered on the pages; no fake or sample page text when a real document is available.
- Minimal top controls: back, book title, bookmark, typography (“Aa”), and menu.
- Page number and a slim gold progress slider at the bottom.
- Page-turn animation should feel like a physical page moving, with touch targets that work on iPhone.

### 5. Reader Settings
- Dark, quiet settings sheet/screen with a clear title and close action.
- Appearance previews for Light, Sepia, Dark, Night; Dark selected in the reference.
- Typography selector (Georgia in the reference), text-size slider, line-spacing slider.
- Small theme swatches and an Advanced Options row.
- Night Mode toggle.
- Keep settings controls functional and persist selections.

### 6. Discover
- Curated editorial discovery page, not a social/community feed.
- Search affordance in the header.
- Featured Collection hero card with moody library/book photography, a short editorial description, and gold Explore Collection action.
- Categories section with image-led Fantasy, Mystery, Sci-Fi tiles.
- Recommended For You horizontal book-cover strip.
- Same bottom navigation, Discover selected.
- Community/reviews functionality should remain accessible elsewhere; do not replace the Discover design with a feed.

### 7. Import Books
- Focused dark import screen with title and close action.
- Subtitle: “Add books from your device or cloud”.
- Three distinct source rows: Files, iCloud Drive, Other Apps, each with its own icon, title, and explanatory subtitle.
- Elegant open-book illustration near the bottom.
- Supported formats called out clearly: PDF, EPUB, TXT.
- Import must actually copy/attach the selected document and make it available in the reader; do not present nonfunctional source choices.

### 8. Stats and More / Profile
- Reference presents Stats and More as a paired experience.
- Stats: Reading Streak, Total Reading Time, Books Finished, and a Your Progress section with circular annual-goal progress and a small bar chart.
- More: profile image, display name, email, and a concise settings list: Reading Goals, Appearance, Notifications, Backup & Sync, About Folio, Help & Support, Sign Out.
- Use real values where tracked. Do not invent streaks, reading time, goals, ratings, or review counts.

## Implementation priorities

1. Preserve all existing library data, account/authentication, file imports, and reading progress.
2. Restore the Home and Library visual hierarchy first.
3. Make Discover a curated book-discovery screen while preserving Community and reviews as separate functionality.
4. Align Book Details and the physical 3D reader to the reference.
5. Add/align Reader Settings, Import, Stats, and More without removing working features.
6. Build and verify on the existing unsigned physical-iPhone IPA workflow after code changes.

## Non-goals

- Do not replace the original concept with a new redesign.
- Do not change README.md as part of this restoration.
- Do not claim a visual screen is implemented until its SwiftUI implementation exists and has been built.
- Do not claim a build or IPA succeeded until GitHub Actions reports success and the artifact is available.
