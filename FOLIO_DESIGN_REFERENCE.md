# Folio — Original November 22 Design Reference

**SOURCE OF TRUTH:** The original image in the user's ChatGPT Library, “Folio: A Luxurious Reading App Showcase.png”. It is an eight-screen, two-row showcase. This is the exact visual target the user approved and explicitly wants reproduced, not a loose inspiration.

The goal is a faithful recreation of the screenshot's visible UI: same composition, hierarchy, proportions, spacing, typography, color, imagery, materials, controls, borders, shadows, and navigation. Do not reinterpret, modernize, simplify, or substitute another design. Compare every implemented screen side-by-side with its corresponding panel in the original image and adjust until it matches as closely as iOS allows.

The screenshot contains example Dune / 1984 / Hobbit / Metamorphosis / Pride and Prejudice content and illustrative statistics. These are visual examples only: use the user's actual books and real stats in the live app, but preserve the exact visual treatment and layout.

## Global visual match

- Portrait iPhone screens, near-black espresso / deep walnut surfaces, warm photographic bookshelf and desk backgrounds, subtle warm lamp lighting.
- Fine warm-bronze/gold rounded device/screen outlines and thin warm separators.
- Restrained amber-gold accents for selected tabs, primary actions, icons, stars, sliders, and small labels.
- Warm ivory/cream serif display text; small readable serif/sans-serif supporting labels matching the image's restrained editorial look.
- Real photographic/book-cover imagery, not gradients or generated placeholder cards where the reference shows photography or a cover.
- Compact rounded dark translucent cards, thin brown borders, subtle shadows and soft depth.
- Five-item bottom navigation exactly as shown on Home, Library, Discover, and Stats/More: Home, Library, Discover, Stats, More. Selected item is gold; inactive items are muted warm grey.
- Keep status bar, safe-area, and bottom home-indicator proportions native to iPhone. Scale the reference composition responsively; do not rearrange it into a different design.
- No new accent palette, no neon, no generic dashboard components, no oversized spacing, no replacement typography, no arbitrary redesign.

## Screen 1 — Home (top-left panel)

- Full-height, dark photographic library/bookshelf background. Shelves and a warm lamp are visible behind the content.
- Large white/ivory serif “Folio” wordmark at upper left; small circular gold profile icon at upper right.
- Greeting below: “Good evening, Reader 👋” in large serif text, split over two lines.
- Wide dark translucent Continue Reading card: cover thumbnail on left; Continue Reading label, title, author, progress and time remaining in the middle; circular gold play button on right.
- “Your Library” section heading with small gold “See all >” aligned right.
- Three equal compact rounded tiles: All Books, Favorites, Recently Read. Each has a gold icon, centered serif label, and small count.
- “Recently Added” heading and gold “See all >”; horizontal row of tall real cover thumbnails.
- Bottom tab bar as specified above.

## Screen 2 — Library (top-second panel)

- Same dark photographic library backdrop and warm accents.
- Large white serif “Library” title at top.
- Rounded search field with magnifying-glass icon and placeholder.
- Four compact pill filters: All (selected gold), EPUB, PDF, TXT.
- Tight vertical list of books. Each row has a portrait cover at left, title and author, progress/time-left or completion state below, and a small trailing overflow or completion icon.
- Fine horizontal separators between rows; no large cards or excessive padding.
- Bottom tab bar with Library selected.

## Screen 3 — Book Details (top-third panel)

- Full-screen dark, warmly lit photographic background.
- Small gold “‹ Library” back affordance at top-left; share icon at top-right.
- Large centered, upright book cover in the upper half, with soft natural shadow.
- Large left-aligned white serif title; author beneath in warm gold serif.
- Gold star row and compact rating/review count.
- Thin horizontal reading progress bar with gold fill and percentage at right.
- Short synopsis paragraph in small warm-white text.
- Three small outlined genre pills.
- Wide rounded amber-gold Continue Reading button, then a dark outlined View Details button.
- This is a book-detail composition, not the current generic 3D preview page. Retain the existing 3D interaction as a feature without changing this visual arrangement.

## Screen 4 — Reading Experience (top-right panel)

- Full-screen close-up of a real open hardcover book on a dark walnut desk / library surface.
- The book occupies nearly the entire screen width and most of its height. Thick visible page block, curved cream paper, central binding/gutter, subtle paper texture, warm shadows and realistic depth.
- Page content is actual imported document content mapped onto the page surface. The screenshot's chapter title and text are examples; do not replace the live user's book with sample text.
- Minimal top row: back chevron, centered book title, bookmark, “Aa”, and menu.
- Small centered page number below the book and a thin gold progress slider near the bottom.
- Page turning must animate the physical page, not simply replace a flat rectangular image. Keep the visual composition from the screenshot.

## Screen 5 — Reader Settings (bottom-left panel)

- Dark walnut/espresso settings surface with centered serif “Reader Settings” title and gold close X.
- “Appearance” label and four equal preview tiles: Light, Sepia, Dark (gold outlined selected), Night. Each tile shows a tiny page preview.
- “Typography” label and a compact row with “Aa” and Georgia dropdown.
- “Text Size” slider with small/large A endpoints and gold thumb.
- “Line Spacing” slider with compact alignment/spacing icons and gold thumb.
- “Themes” row of four circular color swatches.
- “More Settings” row with “Advanced Options >”.
- Bottom Night Mode row with moon icon and gold toggle.
- Preserve the exact compact settings-sheet rhythm and hierarchy.

## Screen 6 — Discover (bottom-second panel)

- Dark photographic library background.
- Serif “Discover” title at upper left and gold search icon at upper right.
- Large rounded featured collection hero: atmospheric warm library/book photograph on the right, small uppercase “FEATURED COLLECTION” label, large serif “Timeless Classics” title, short editorial description, and gold Explore Collection button.
- “Categories” heading with “See all >” and three image-led portrait tiles: Fantasy, Mystery, Sci-Fi.
- “Recommended For You” heading with “See all >” and a horizontal strip of actual book covers.
- Bottom tab bar with Discover selected.
- Do not use the Community/social feed as the Discover screen. Preserve Community elsewhere as a separate feature.

## Screen 7 — Import Books (bottom-third panel)

- Focused dark screen with centered serif “Import Books” title and gold close X.
- Centered subtitle: “Add books from your device or cloud”.
- Three large rounded dark source rows with warm brown borders:
  - Files — folder icon, “Browse files on your device”
  - iCloud Drive — cloud icon, “Access your iCloud files”
  - Other Apps — grid icon, “Open from other apps”
- Large elegant open-book illustration near the bottom.
- Footer text: “Supported formats: PDF, EPUB, TXT”.
- Each source row must open a real working import flow. Preserve this exact layout.

## Screen 8 — Stats + More (bottom-right panel)

- One paired two-column composition in the reference, with Stats selected in the left pane and More/profile on the right; retain the tab navigation along the bottom.
- Stats pane: top segmented “Stats” / “More” switch with Stats selected and gold underline.
- Three compact metric cards stacked vertically: Reading Streak with flame icon and day count; Total Reading Time with clock icon and duration; Books Finished with check icon and count.
- “Your Progress” section with circular annual goal percentage, books-read/goal caption, and small gold/brown bar chart.
- More pane: circular profile image, display name, email; compact list rows with small gold icons and chevrons: Reading Goals, Appearance, Notifications, Backup & Sync, About Folio, Help & Support, Sign Out.
- Use real values and account information; never hard-code the screenshot's illustrative stats or profile.

## Functionality that must remain real

- Preserve current account/authentication, user profile, book records, favorites, reading status/progress, imports, and any working community/review features.
- PDF/EPUB/TXT import must use real selected files. Real document pages must be rendered inside the 3D book.
- Every visible control must work; do not make a static mockup and claim it is the finished app.
- Do not delete, overwrite, or migrate existing user data as part of the visual restoration.

## Acceptance criteria

1. Each of the eight screens is compared against its matching panel in the original showcase.
2. Layout, relative sizing, alignment, typography, colors, imagery, card treatments, controls, and navigation match the reference. Only unavoidable device-size differences are acceptable.
3. No extra redesign choices or alternate aesthetic are introduced without the user's explicit approval.
4. Existing features and user data remain intact.
5. The app builds successfully for the existing physical-iPhone IPA workflow before claiming completion.
6. README.md remains untouched.

## Non-goals

- Do not treat this brief as loose inspiration.
- Do not invent a replacement visual identity.
- Do not claim a screen is restored until its actual SwiftUI implementation has been changed and verified.
- Do not claim a build or IPA succeeded until GitHub Actions reports success and the artifact is available.
