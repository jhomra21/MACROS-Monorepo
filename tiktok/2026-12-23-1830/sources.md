# Sources

| Item | Number | Official source |
| --- | --- | --- |
| Member's Mark Pumpkin Pie, 1/12 pie (137 g), the label scanned in the app frames | 370 cal | https://world.openfoodfacts.org/product/0193968901394 |
| SkinnyPop Original Popcorn, about 3 3/4 cups (28 g), the label scanned in the app frames | 150 cal | https://world.openfoodfacts.org/product/0816925020272 |
| Sargento String Cheese, 1 piece (28 g), the label scanned in the app frames | 80 cal | https://world.openfoodfacts.org/product/0046100007150 |
| Cal-Organic Cut & Peeled Baby Carrots, 3 oz (85 g), the label scanned in the app frames | 35 cal | https://world.openfoodfacts.org/product/0078783000418 |
| Swiss Miss Reduced Calorie Hot Cocoa Mix, 1 envelope (11 g), the label scanned in the app frames | 35 cal | https://world.openfoodfacts.org/product/0070920476568 |
| The four foods, total (caption only) | 300 cal (150 + 80 + 35 + 35) | https://world.openfoodfacts.org/product/0816925020272 |

Product and label photos: Open Food Facts contributors, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Numbers were read off the Nutrition Facts label photo. Remade into formats.md F2 ("Does X have more calories than these?"), replacing "big holiday dinner"; pumpkin, not the pecan pie the Dec 13 video used. The answer line comes after the app.

The app frames show real MACROS (release/1.3 Debug, MACROS_UI_FIXTURE=1, MACROS_FIXTURE_PRO=1, iPhone Air simulator, status bar 9:41) reading five real Nutrition Facts label photos from Open Food Facts through the camera sheet's Choose a Photo path (MACROS_FIXTURE_CAMERA_IMAGE hands the picked file to the same import the Photos picker uses): the pie at 370 kcal a slice, then SkinnyPop 150, Sargento 80, baby carrots 35 and the cocoa 35. Open Food Facts' database lists the carrots at 30 kcal; the label photo, which the app read, says 35. Labels that carry no product name were named by typing ("Pumpkin pie", "Popcorn", "Baby carrots", "Light hot cocoa"); the typing, the reading wait and idle holds are cut, nothing is sped up.

Label photos read by the scanner (Open Food Facts contributors, CC BY-SA 4.0): https://images.openfoodfacts.org/images/products/019/396/890/1394/3.jpg (Member's Mark), https://images.openfoodfacts.org/images/products/081/692/502/0272/4.jpg (SkinnyPop), https://images.openfoodfacts.org/images/products/004/610/000/7150/5.jpg (Sargento), https://images.openfoodfacts.org/images/products/007/878/300/0418/8.jpg (Cal-Organic), https://images.openfoodfacts.org/images/products/007/092/047/6568/1.jpg (Swiss Miss). Committed copies: public/carousel/scan-<barcode>.jpg (scaled to 1600 px).

## Hook candidates (hooks.md)

1. H16: Counting calories? Is one slice of pumpkin pie more than these? (chosen: M1 curiosity gap. 2-second test: audience, people counting calories, first; tension, one slice against four foods on screen; specific promise, the slice against these four; payoff, the app reads all five labels and the last line says the slice is 370, the caption adds that the four are 300)
2. H16: One slice of pumpkin pie or all four of these?
3. H14: Same calories? A slice of pie or a whole snack plate
4. H17: Nobody told me this about store-bought pumpkin pie
5. H15: You're eating four snacks' worth if you take this slice
6. H6: I don't care how thin the slice is, guess this one
7. H5: If pumpkin pie is on the table this week, watch this
8. H20: If you're on a deficit at Christmas dinner, read this label
9. H16: Popcorn, cheese, carrots and cocoa, or one slice of pie?
10. H21: There's one dessert that outweighs four snacks

## Images

| File | Owner | Licence | Source page | Image URL | Crop |
| --- | --- | --- | --- | --- | --- |
| off-0193968901394.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0193968901394 | https://images.openfoodfacts.org/images/products/019/396/890/1394/front_en.4.full.jpg | none |
| off-0816925020272.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0816925020272 | https://images.openfoodfacts.org/images/products/081/692/502/0272/front_en.7.full.jpg | none |
| off-0046100007150.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0046100007150 | https://images.openfoodfacts.org/images/products/004/610/000/7150/front_en.47.full.jpg | none |
| off-0078783000418.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0078783000418 | https://images.openfoodfacts.org/images/products/007/878/300/0418/front_en.35.full.jpg | none |
| off-0070920476568.jpg | Open Food Facts contributors | CC BY-SA 4.0 | https://world.openfoodfacts.org/product/0070920476568 | https://images.openfoodfacts.org/images/products/007/092/047/6568/front_en.22.full.jpg | none |
