# Fix 1 draft: separate MACROS from other "Macros" apps

Status: draft. Nothing is live. Needs owner approval before it goes on the site.
Evidence: accuracy.md. In 8 of 10 branded answers, ChatGPT and Claude described another app.

## Sentence for /what-is-macros/ and the About or FAQ section

> MACROS: Nutrition Tracker (macrosios.com) is a separate app from Macros - Macro Tracker by JosmanTek (macros.app), Macros - Eat. Log. Weigh in., and other apps with similar names. Ours is on the App Store at https://apps.apple.com/app/id6767565938, is iPhone only, and keeps your food log on your device with no account.

## FAQ entry for the home page

Question: Is MACROS the same as other "Macros" apps?
Answer: No. MACROS: Nutrition Tracker is made for iPhone and found at macrosios.com. Check the App Store link on this page to get the right one.

## JSON-LD for the home page (verify against the live listing before use)

```json
{
  "@context": "https://schema.org",
  "@type": "MobileApplication",
  "name": "MACROS: Nutrition Tracker",
  "alternateName": ["MACROS for iPhone", "MACROS app", "macrosios"],
  "url": "https://macrosios.com/",
  "operatingSystem": "iOS 26 or later",
  "applicationCategory": "HealthApplication",
  "downloadUrl": "https://apps.apple.com/app/id6767565938",
  "description": "iPhone calorie and macro tracker. Your food log stays on your device and you need no account to track.",
  "offers": { "@type": "Offer", "price": "0", "priceCurrency": "USD" }
}
```

## Also

- Use "MACROS: Nutrition Tracker" in the App Store name, the site title and press mentions.
- Add macrosios.com to the App Store listing's support and marketing URL fields if not set.
- Do not claim other apps are worse. State what this app is.
