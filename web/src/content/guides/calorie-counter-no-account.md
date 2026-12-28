---
title: "Calorie counter for iPhone: no account, no sign-up"
description: "Track calories and macros on iPhone with no account. See what stays on your phone, what food lookups and meal photos send, and what is free."
published: 2026-11-18
updated: 2026-12-28
draft: false
image: ../../assets/app-images/app-home.png
imageAlt: "MACROS food diary with daily calorie and macro totals above the logged foods"
imageCaption: "Your daily food log is stored on the iPhone."
related:
  - guides/how-macros-works-offline
  - guides/how-label-scanning-works
  - guides/how-to-set-macro-goals
  - blog/serving-size-vs-whole-package
faqs:
  - question: "Does MACROS require an account to track food?"
    answer: "No. You can log food without creating an account or signing in."
  - question: "Does MACROS send my food diary when I search?"
    answer: "No. A text search sends what you type, and a barcode lookup sends the barcode number. Neither request includes your food diary."
  - question: "Can I use MACROS without internet?"
    answer: "Yes, for logging by hand, saved and bundled foods, and label reading. Online food search, new barcode lookups, and meal photo estimates need a connection."
---

MACROS is a calorie and macro tracker for iPhone that needs no account. You can start logging without signing in, and your food diary stays on your iPhone.

It is called MACROS: Nutrition Tracker and requires iOS 26 or later.

## What stays on the iPhone and what is sent?

| Information | Where it goes |
| --- | --- |
| Food logs, saved foods and meals, goals, body profile, and weight entries | They stay in the app's protected container on the iPhone |
| Food search text | To the MACROS food-search service, which queries Open Food Facts and USDA FoodData Central |
| Barcode number of a food not yet saved | To the same service, which queries Open Food Facts |
| Nutrition label text | Recognized on the iPhone |
| Meal photo | A smaller copy goes through the MACROS service to Google Gemini for an estimate. MACROS does not store meal photos |
| Display name, optional goals, today's totals, and today's foods if you choose | To people you choose, only if you turn on sharing |

Search and barcode requests include standard network details, such as your IP address. The app also sends anonymous counts, such as for purchases. The [privacy policy](/privacy/) describes each of these.

The camera that reads labels also estimates meals. The [scanning guide](/guides/how-label-scanning-works/#when-does-a-photo-leave-the-iphone) explains when a photo is sent.

## How does optional sharing work?

Sharing is separate from tracking and starts off. When you turn it on, the app creates a sharing profile on your device instead of an account. For each person, you choose Nothing, Macros, or Macros + Foods. Sharing needs a network connection. The [privacy policy](/privacy/#optional-sharing-circle) lists the fields sent and how to stop.

## What is free without an account?

Food logging, search, barcode and label scans, history, and personal widgets are free. You also get 5 meal photo scans without Pro. [See what is free and what Pro adds](/pro/).

## Can I export the food diary?

Backup export, CSV log export, and backup import are MACROS Pro features. The app creates a file that you save or share through iOS. Export does not upload anything to a MACROS account.

Read [what works offline](/guides/how-macros-works-offline/) or [the full MACROS product facts](/what-is-macros/).
