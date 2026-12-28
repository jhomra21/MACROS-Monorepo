---
title: "Offline calorie counter for iPhone: what works in MACROS"
description: "Yes. Log food, search saved foods, and read nutrition labels offline. Online food search, new barcode lookups, and meal photos need a connection."
published: 2026-11-18
updated: 2026-12-28
draft: false
image: ../../assets/app-images/app-add-food.png
imageAlt: "MACROS food search showing on-device matches and online search results"
imageCaption: "The search screen separates foods saved on the device from online results."
related:
  - guides/calorie-counter-no-account
  - guides/how-label-scanning-works
  - guides/how-to-set-macro-goals
  - blog/serving-size-vs-whole-package
faqs:
  - question: "Does MACROS work fully offline?"
    answer: "Your food diary does. Online lookups, meal photo estimates, and optional sharing use the network."
  - question: "Can I log food without internet?"
    answer: "Yes. Enter it by hand or pick a food saved on the iPhone."
  - question: "Can MACROS read a nutrition label offline?"
    answer: "Yes. Apple Vision recognizes the label text on the iPhone."
---

Yes, MACROS works offline for logging food, searching saved and bundled foods, and reading nutrition labels. Online food search, barcode lookup for a new product, and meal photo estimates need a connection.

MACROS: Nutrition Tracker is an iPhone app for iOS 26 or later. Tracking needs no account, online or off.

## What works without a connection?

| Action | Works offline? | What to know or what is sent |
| --- | --- | --- |
| Log food by hand | Yes | Enter the details and check them before saving |
| Add a saved food or meal | Yes | It is stored on the iPhone |
| Search common foods | Yes | The list comes with the app |
| Read a nutrition label | Yes | Text recognition runs on the iPhone |
| Scan the barcode of a saved food | Yes | The app finds it on the iPhone |
| Search foods online | No | Your search text is sent |
| Look up a new barcode | No | The barcode number is sent |
| Estimate a meal photo | No | A smaller copy of the photo is sent |

## How do you keep logging when a lookup cannot run?

Use a saved or bundled food, enter the food by hand, or scan its nutrition label. Check the serving and nutrients before you log. MACROS does not assume a gram weight for a serving listed only by volume.

## What do online requests send?

Food search text and barcode numbers go to the MACROS Cloudflare Worker. A search queries Open Food Facts and USDA FoodData Central. A barcode lookup queries Open Food Facts. Both requests include standard network details, such as your IP address, and neither includes your food diary. See the [privacy policy's lookup details](/privacy/#food-search-and-barcode-lookup).

If you scan a meal, a smaller copy of the photo goes through the MACROS service to Google Gemini for an estimate. MACROS does not store meal photos. A photo that does not read as a nutrition label can be [treated as a meal](/guides/how-label-scanning-works/#when-does-a-photo-leave-the-iphone).

Optional sharing also needs a network connection. It starts off, and it sends only what you choose for each person.

## Can I export food logs?

Backup export, CSV log export, and backup import are MACROS Pro features. When you export, the app creates a file that you can save or share using iOS. See [what is free and what Pro adds](/pro/).

Read [calorie counting with no account](/guides/calorie-counter-no-account/) or [what is MACROS?](/what-is-macros/) for more.
