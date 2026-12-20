---
title: "iPhone Calorie Counter Lock Screen Widgets"
description: "What to check in an iPhone calorie counter widget, and which MACROS Lock Screen widget facts the current source confirms."
published: 2026-12-20
updated: 2026-12-20
draft: false
image: ../../assets/app-images/app-widgets.png
imageAlt: "MACROS Home Screen widgets showing daily calorie and macro totals"
imageCaption: "The daily widget presents calorie and macro progress at a glance."
related:
  - guides/how-to-set-macro-goals
  - guides/free-vs-paid-calorie-tracker
  - guides/iphone-calorie-tracker-no-account
faqs:
  - question: "Does MACROS have a Lock Screen widget?"
    answer: "Yes. The current MACROS App Store listing says it includes Lock Screen widgets."
  - question: "Are personal MACROS widgets free?"
    answer: "Yes. Personal widgets are included in the free tier."
  - question: "What can the daily widget show?"
    answer: "The daily widget source uses the day's calorie and macro totals and goal progress. Lock Screen layouts are constrained by the selected widget family."
---

MACROS includes personal widgets in its free tier, with 2 Home Screen sizes and 3 Lock Screen families. Its daily Lock Screen widget shows calorie and macro totals, with layout depending on the selected family.

MACROS makes this page; here is how we checked. We read the current app listing and widget source. We did not test refresh timing across devices or claim that every layout displays every metric.

| What to compare | MACROS fact confirmed today | Source |
| --- | --- | --- |
| Home Screen placement | Small and medium daily widgets are supported | [Daily widget source](https://github.com/jhomra21/MACROS-Monorepo/blob/main/cal-macro-tracker/CalMacroWidget/DailyMacroWidget.swift) |
| Lock Screen placement | Accessory inline, circular, and rectangular families are supported | [Lock Screen widget source](https://github.com/jhomra21/MACROS-Monorepo/blob/main/cal-macro-tracker/CalMacroWidget/DailyMacroAccessoryWidget.swift) |
| Daily information | Calorie and macro totals with goal progress are used by the daily widget | Same source |
| Free or paid | Personal widgets are free; shared-person widgets require Pro | [Plan details](/pro/) |
| App compatibility | iPhone, iOS 26 or later | [Official App Store listing](https://apps.apple.com/us/app/macros-nutrition-tracker/id6767565938) |

The widget family determines the available layout. Do not assume a compact Lock Screen widget shows the same information as a larger Home Screen widget. The current source confirms supported families and uses daily totals, but this page does not claim a particular refresh interval.

## Personal and shared-person widgets differ

Personal widgets display your own day's information. The app also has shared-person widgets for a person you connect with; those are a Pro feature. Sharing is optional and distinct from the account-free food diary.

## What should I check before choosing?

Check whether the app supports the Home Screen or Lock Screen placement you need, which metrics fit in each size, whether the widget requires a paid plan, and what it can show about another person. MACROS' personal widgets are free; see the [current plan details](/pro/).

To set the values the widget reflects, read [how to set protein, carb, and fat goals](/guides/how-to-set-macro-goals/).
