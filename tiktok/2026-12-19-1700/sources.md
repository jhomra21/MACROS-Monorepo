# Sources

| Item | Number | Official source |
| --- | --- | --- |
| DiGiorno Three Meat Rising Crust Pizza, 1/6 pizza (128 g), the label scanned in the app frames | 310 cal, 14 g protein | https://world.openfoodfacts.org/product/0071921232986 |
| SkinnyPop Original Popcorn, about 3 3/4 cups (28 g), the label scanned in the app frames | 150 cal | https://world.openfoodfacts.org/product/0816925020272 |
| Sargento String Cheese, 1 piece (28 g), the label scanned in the app frames | 80 cal; 2 pieces 160 cal (the app's servings stepper at 2) | https://world.openfoodfacts.org/product/0046100007150 |
| The pile, total | 310 cal (150 + 160) | https://world.openfoodfacts.org/product/0816925020272 |

Product and label photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off the Nutrition Facts label photo. Remade into formats.md F1 (same calories, two piles), replacing "can you eat pizza and lose weight". The red and green totals appear only in the last beat, after the app.

The app frames show real MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, iPhone Air simulator, status bar 9:41) reading three real Nutrition Facts label photos from Open Food Facts through the camera sheet's Choose a Photo path (the Debug fixture MACROS_FIXTURE_CAMERA_IMAGE hands the picked file to the same import the Photos picker uses), so the on-device label reader does the work: DiGiorno 310 kcal, SkinnyPop 150 kcal, Sargento 80 kcal and then 160 kcal after four taps of the servings stepper (0.25 a tap) to 2. The scanner reads no product name from these labels, so the first two were named "Three meat pizza" and "Popcorn" by typing; the typing, the reading wait and idle holds are cut, nothing is sped up. The DiGiorno label photo is a wide strip, so it was padded with a plain band above and below (no pixels of the label changed) so the camera's crop keeps the whole panel; the label photos are committed as public/carousel/scan-<barcode>.jpg (scaled to 1600 px) and listed below.

Label photos read by the scanner (Open Food Facts contributors, CC BY-SA 4.0): https://images.openfoodfacts.org/images/products/007/192/123/2986/3.jpg (DiGiorno), https://images.openfoodfacts.org/images/products/081/692/502/0272/4.jpg (SkinnyPop), https://images.openfoodfacts.org/images/products/004/610/000/7150/5.jpg (Sargento).

## Hook candidates (hooks.md)

1. H14: Counting calories? One slice of pizza or all of this? (chosen: M1 curiosity gap. 2-second test: audience, people counting calories, in the first two words; tension, one slice against a visibly bigger pile; specific promise, which side costs more; payoff, the app reads each label and the last beat shows 310 against 310)
2. H14: Same calories, way more food: one slice of pizza or this?
3. H16: Pizza slice or this whole pile. Which has more calories?
4. H17: Nobody told me this about one slice of frozen pizza
5. H15: You're eating a whole snack pile if you have this slice
6. H6: I don't care how thin the slice looks, guess this one
7. H5: If pizza night is tonight, watch this first
8. H20: If you're on a deficit and love pizza, watch this
9. H14: 310 calories of pizza or 310 calories of this?
10. H21: There's one reason a slice of pizza never fills you up

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| off-0071921232986.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0071921232986 | https://images.openfoodfacts.org/images/products/007/192/123/2986/front_en.30.full.jpg | none |
| off-0816925020272.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0816925020272 | https://images.openfoodfacts.org/images/products/081/692/502/0272/front_en.7.full.jpg | none |
| off-0046100007150.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0046100007150 | https://images.openfoodfacts.org/images/products/004/610/000/7150/front_en.47.full.jpg | none |
