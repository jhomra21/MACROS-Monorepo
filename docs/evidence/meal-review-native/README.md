# Meal photo review, native grouped list

The "Scan a Meal" review step is now an inset grouped list: one card per food (what the photo showed, a Food row that opens the picker, a right-aligned Amount field, calories with protein/carbs/fat in the macro ring colors), a Total card, and the standard bottom pinned Log Meal bar. Macro colors follow the Today rings palette (custom colors with Pro). While an amount field has focus the bar is hidden, the focused Amount row scrolls above the keyboard, and a bold Done in the navigation bar is the only action; there is no floating keyboard Done.

| File | Shows |
| --- | --- |
| `before-light.png` | Previous screen |
| `after-light.png` | New screen |
| `after-keyboard.png` | New screen, keyboard up on the 2nd food, nav-bar Done |
| `after-dark-total.png` | Dark mode, Total card |
| `after-ax5.png` | Largest accessibility text size |

Captured on iPhone 17, iOS 27.0, from `MealPhotoUITests` with the `typical-plate` mock.
