# MACROS marketing captures

Captured on the iPhone Air simulator (iOS 27.0) on 2026-12-14 at 1260 × 2736.
The PNGs retain the simulator's full-resolution output. Their combined size
exceeds the repository's usual 2 MiB evidence guideline because these are
full-resolution marketing assets.

## Available

- `meal-photo.png`: Real plated meal photo with the estimate sheet open,
  showing 497 kcal and protein, carbs, and fat. Photo: “Pan roasted salmon on
  a bed of succotash, brown rice mix, and cherry San Marzano tomatoes” by
  naotakem, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/),
  [source photo](https://www.flickr.com/photos/12832970@N00/26628010493/).
- `today-left.png`: Light-mode Today screen with 890 kcal left and the macro
  rings in their remaining view.
- `log-again.png`: The `Log Again` swipe action is visible on a food row in the
  Add Food sheet. It is not the requested Today-screen variant.

## Not captured

- `widgets-home.png` and `lockscreen-widgets.png`: Not captured. Xcode 27's
  simulator UI automation could not control the Home Screen because its
  `SimulatorKit.framework` is missing from this Xcode installation.
- A Today-screen `Log Again` swipe state: The existing UI-test route exposes
  this action in Add Food, not on Today.

The screenshots came from existing UI-test scenarios and were not modified
except for lossless PNG compression of `meal-photo.png`.
