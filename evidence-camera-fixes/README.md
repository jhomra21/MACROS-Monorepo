# Camera fixes evidence (2026-12-02, fix/camera-card-build51)

Simulator iPhone 17 (iOS 27.0), UI-test fixtures. Light and dark launches render the same dark camera glass card by design (matches the barcode card), so the light/dark pairs look identical.

- packaged-rows-*.png: thumbnails, two-line names, brand + serving, chevron, kcal; "Add nutrition" row ranked last; duplicate removed.
- packaged-detail-*.png: expanded Del Monte detail with the full Servings section and the footer inside one card.
- failure-before-shutter.png / failure-after-shutter.png: "No meal found" then shutter runs our own capture and returns to the failure card, no system camera.
- packaged-morph.mp4: list row grows in place into detail and back.
