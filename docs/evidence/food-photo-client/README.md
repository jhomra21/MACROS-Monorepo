# Food photo client scaling (2026-12-17)

Branch `feat/food-photo-client-scale`. Photos are decoded with ImageIO at the pixel size a view draws, off the main actor, and kept in a byte-bounded memory cache. Failed downloads are not retried for 60 s. Cutouts are stored as HEIC with alpha.

## Cutout size measurement

`measure-cutouts.swift` mirrors `FoodCutoutGenerator` on macOS (Vision foreground mask, 0.10 to 0.88 coverage gate, crop, 400 px long edge) and encodes each accepted cutout as PNG and as HEIC (quality 0.8). Run: `swiftc -O measure-cutouts.swift -o measure && ./measure photo1.jpg photo2.jpg`.

The source is the 400 px Open Food Facts JPEG the Worker's `detail` size serves (`IMAGE_SIZE_PIXELS.detail`). The deployed Worker's image route answered 503 during the run, so the photos came straight from `images.openfoodfacts.org/images/products/<key>.400.jpg`. Keys came from the Worker's search results.

| Photo | Source JPEG | PNG cutout | PNG / source | HEIC cutout |
| --- | ---: | ---: | ---: | ---: |
| OFF 001/300/001/4458 | 17,695 | 85,111 | 4.81x | 14,317 |
| OFF 002/840/000/1106 | 41,621 | 256,654 | 6.17x | 44,052 |
| OFF 004/228/500/9330 | 27,233 | 226,389 | 8.31x | 24,879 |
| OFF 003/663/107/9740 | 13,563 | 88,661 | 6.54x | 15,048 |
| OFF 869/057/914/0591 | 19,552 | 33,271 | 1.70x | 9,846 |
| OFF 890/176/401/2914 | 17,547 | 137,840 | 7.86x | 15,750 |
| Fixture 000-000-000-0001 | 8,178 | 5,363 | 0.66x | 1,501 |

Six real products: PNG cutouts total 827,926 bytes against 137,211 bytes of source JPEG, 6.03x in aggregate and 5.90x on average per photo. That is over the 3x gate, so cutouts are now HEIC (123,892 bytes for the same six, 0.90x of the source and 6.7x smaller than the PNGs). The other fixture photo (`000-000-000-0000`) produced no Vision instance. HEIC read back with alpha: every encoded file decoded with its transparent pixels intact.

Existing `.png` cutouts are still read. New ones are written with a `.heic` name. A device that cannot encode HEIC falls back to PNG bytes under the same name; ImageIO reads by content.

## Not covered

`FoodImagesUITests.testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline` fails at its "Logged food should display its formatted brand" step (line 56) on `origin/main` and on this branch alike, so its offline-relaunch half did not run. The unit test `testLoggedPhotoStillRendersWhenTheNetworkIsOffAndTheStoreIsNew` covers A3.
