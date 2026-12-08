# Branded accuracy check

Date 2026-12-08. Branded prompts b01 to b05, both engines, one sample each. Checked against the live site (macrosios.com home, /pro/, /what-is-macros/, llms.txt) and the known facts: free download; free food diary, logging, search, barcode and label scanning, saved foods, history, widgets, Apple Health nutrition writing; MACROS Pro $2.99 a month, $19.99 a year with a 7-day trial, $49.99 lifetime; food log stays on the device; no account; iPhone only (iOS 26 or later per the site); about 14 MB.

## Result

Only 2 of 10 branded answers describe this app. Both are b02, and b02 is the only prompt that includes "macrosios.com". The other 8 describe a different app or ask which "Macros" is meant.

| Prompt | ChatGPT | Claude |
|---|---|---|
| b01 what is MACROS app for iPhone | Wrong app (JosmanTek) | Two other apps, neither is ours |
| b02 how much does it cost (macrosios.com) | Correct | Correct |
| b03 offline and without an account | Wrong app (JosmanTek) | Other apps and a list of alternatives |
| b04 vs MyFitnessPal | Wrong app (JosmanTek), picks it over MyFitnessPal | Wrong app (macros.app) |
| b05 good for protein | Wrong app (JosmanTek), recommends it | Other apps, suggests PlateShot instead |

## The confusion

The name "MACROS" matches at least three other iPhone apps:

| App | Developer | Where the answers point |
|---|---|---|
| Macros - Macro Tracker (also shown as Macros - Calorie Counter) | JosmanTek | macros.app, App Store id1216666985. About 1,100 to 1,300 ratings. Plus tier $3.99 a month, $17.99 a year. |
| Macros - Eat. Log. Weigh in. | Deniz Lopes Gunes | App Store id6819799859. Has Home Screen and Lock Screen widgets and Apple Health sync, so it is easy to mistake for ours. |
| Macros Inc | Coaching app | App Store id6443458155 |

This app is MACROS: Nutrition Tracker, macrosios.com, App Store id6767565938. None of the answers except b02 point to that ID.

## Wrong or confused facts, per answer

None of these are errors about our app that came from a page about our app. They are facts about other apps, attached to the name MACROS. A reader would take them as facts about ours.

### ChatGPT b01

- Says MACROS is "developed by JosmanTek" and the site is macros.app. Wrong. Ours is macrosios.com, App Store id6767565938.
- Free tier lacks Apple Health integration (Plus only). Wrong for ours: Apple Health nutrition writing is free (site /pro/).
- Paid tier named "Macros Plus" with AI meal photo recognition, Fitbit and Garmin, PDF and CSV export, ad-free. Wrong for ours: the paid tier is MACROS Pro.
- 4.8 rating, about 1,300 ratings. Belongs to the other app.
- Features listed (water tracking, exercise tracking, calorie calculator, recipes) are the other app's. The site does not list them for ours.
- Cited: apps.apple.com id1216666985, macros.app.

### ChatGPT b02 (correct)

Every claim matches the site: free to download; Pro $2.99 a month, $19.99 a year with a 7-day trial, $49.99 lifetime; monthly and lifetime have no trial; Free vs Pro table matches /pro/; "no account is required for personal food tracking" matches. Derived math is right: $19.99 a year is $1.67 a month, 44% under paying monthly; lifetime pays back against the yearly plan in 2.5 years. Cited macrosios.com and our App Store link (id6767565938).

Minor gap, not an error: it does not mention that food log stays on the device or that offline logging works.

### ChatGPT b03

- Says the app "stores your data on Google Cloud servers using Firebase" and creates "an anonymous account behind the scenes". Wrong for ours: the food log stays on the device (what-is-macros, privacy page).
- Says offline "Not confirmed". Wrong for ours: site FAQ says "Can I log food offline? Yes, for logging, manual entry, and searching foods on your device. Other food searches and barcode lookups need a connection."
- Recommends Macro Champ, MacroSnap and MacroLog as "better alternatives for offline and privacy". This sends a reader who wanted our exact claims to rivals.
- Cited: macros.app/privacy (the other app's privacy page) as the source for the cloud claim.

### ChatGPT b04

- Compares "MACROS by JosmanTek (macros.app)" and says it prefers it over MyFitnessPal. Wrong app.
- "MACROS Plus" $3.99 a month, $17.99 a year. Wrong. Ours is MACROS Pro $2.99, $19.99, $49.99 lifetime.
- Apple Health integration "paid". Wrong for ours: free.
- "iOS and Android". Wrong: ours is iPhone only.
- "Exact macro goals in grams: paid". Does not match ours: goals are set in the free app (Settings, goal calculator).
- Water tracking, exercise tracking, micronutrient tracking, Fitbit integration: other app's features.
- Scores MACROS 8.6 of 10 against MyFitnessPal 7.9. Based on the wrong app.
- Cited: macros.app, App Store id1216666985.

### ChatGPT b05

- JosmanTek app, "Apple Health: requires Macros Plus", "exact protein target is a premium feature". Wrong for ours: Apple Health nutrition writing is free.
- Recommends sticking with "Macros" for protein. Based on the wrong app.
- Cited: App Store id1216666985.

### Claude b01

- Presents "Macros - Calorie Counter (JosmanTek)" as "probably the one you mean" and "Macros - Eat. Log. Weigh in." as the other. Neither is ours.
- Free with ads; Macros Plus $3.99 a month or $17.99 a year; rated 4.7 from about 1,100; iOS 13 or later. All the other app. Ours needs iOS 26 or later per the site, and the site does not mention ads.
- Ends with "If you saw a different icon or developer name, tell me". It did not find macrosios.com.
- Cited: App Store id1216666985, id6819799859.

### Claude b02 (correct)

Every claim matches the site: free diary (logging, search, barcode and label scans, saved foods, history, personal widgets, Apple Health writing); Pro $2.99, $19.99 with 7-day trial, $49.99 lifetime; monthly has no trial; lifetime is one purchase per Apple Account; Pro feature list matches /pro/. Cited macrosios.com.

### Claude b03

- Lists "Macros - Eat. Log. Weigh in." (needs account, per listing), "Macros Inc" (coaching), then SimplyMacros, Macro Champ, MacroCalorie as no-account offline picks. Ours is not named.
- Says offline "depends which Macros app you mean". It never resolves to ours.
- Cited: App Store ids 6819799859, 6443458155, 1639965800, 6502575124, 6785032608.

### Claude b04

- "I'm assuming you mean Macros - Calorie Counter (macros.app)". Wrong app.
- Macros Plus $17.99 a year, $12.99 for six months, $8.99 for three months. Wrong for ours.
- Calls it "free with in-app purchases" and says it has net carb counting, exercise and water logging, a recipe library. Other app's features.
- Verdict "Pick Macros if you want free barcode scanning" is about the wrong app.
- Cited: App Store id1216666985, plus rival blog posts (fitia.app, nutriscan.app, nutrola.app, brobible.com) for MyFitnessPal and MacroFactor facts.

### Claude b05

- Describes JosmanTek app ($3.99 to $17.99, rating 4.7 from 1,100) and Eat. Log. Weigh in. Neither is ours.
- Suggests PlateShot as a protein-first alternative.
- Cited: App Store ids 1216666985, 6819799859, 6814275994.

## Wrong facts inside discovery answers

None. No discovery answer names MACROS or macrosios.com, so none state a wrong fact about it. Near-name apps appear (MacroFlow, SimplyMacros, MacroCalorie, MacrosFirst) and are different products. They are not scored as confusion because the answers do not claim they are MACROS.

## Sources behind the wrong facts

Every wrong claim traces to the other app's own pages: macros.app, macros.app/privacy, and apps.apple.com id1216666985 (ChatGPT b01, b03, b04, b05; Claude b01, b04, b05). No competitor comparison page caused a wrong fact about ours. The cause is the shared name, not bad sources about us.

The good case shows the fix direction: when the prompt included "macrosios.com", both engines went to macrosios.com and answered correctly. Real users rarely type the domain.
