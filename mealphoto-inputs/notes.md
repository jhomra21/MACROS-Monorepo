# Meal Photo fixes: failure modes (written before each fix)

## Fix 1: cooked, not frozen (genericMatch.ts + prompt.md)
Ways it could fail:
1. Penalising preservation words hides the only valid row: "Corn, canned" is the only canned corn, a plain "Corn" query must still match it (penalty is a sort key, never a filter).
2. A query that names the word ("canned tuna", "dried apricots", "smoked salmon") gets penalised anyway. Words in the query must stay free, including via the accepted-cooking map.
3. Produce already has its own processed adjustment (-1); a second penalty would double count and flip fruit/vegetable picks (frozen peas, canned peaches).
4. Tie-break by shorter description could pick "Pancakes, NFS" over "Pancakes, plain": ties only decide when scores are exactly equal, and NFS stays the fallback it is today.
5. Sorting depends on Set insertion order (row order). Add an explicit comparator (score, fewer tokens, lower fdcId) so ordering is independent of pool construction.
6. Silent regressions across the 5k-row table: run old vs new over ~200 names and review every changed match.
7. Prompt sentence makes the model drop real preservation ("canned tuna" photo of a can). Sentence says "unless the package or food is clearly that".


## Fix 2: real portions (generator + worker + app + packaged ranking)
Ways it could fail:
1. Wrong portion for the model's unit: "1 miniature/bite size pancake" 10 g picked for a pancake, or "1 cup, cooked, diced" for "cup". Selection prefers the exact "1 <unit>" label, then medium/regular, then table order; a unit with no matching label selects nothing and the app keeps grams.
2. Portion rows with no gram value or junk ("Quantity not specified" = 20 g, "Guideline amount per fl oz", 0 g, surface/cubic inch) are dropped by the generator.
3. Inventing grams for a volume-only serving: grams only ever come from an FNDDS gram_weight (or the exact US ratio tbsp = 1/2 fl oz, tsp = 1/6 fl oz from the table's own "1 fl oz"). With no count and no unit from the model the app never uses a portion, so a volume-only drink still asks.
4. Double counting: the model's whole-stack grams (120 g) AND count 3 would both apply. When a portion is used, amount = count servings and the grams estimate is ignored for the amount.
5. Count nonsense (0, negative, NaN, 40 pancakes): server clamps to 0 < count <= 100; app also requires finite and positive; the user can still edit servings.
6. Old apps decode the new response: all new fields (portions, portionUnitMatched, count, unit, chain, alternates) are optional; old Decodable ignores unknown keys. New app against old server: fields absent, grams behavior unchanged.
7. Cached drafts: the matcher reuses a cached FoodItem for usda-fndds:<id>; a cached 100 g draft would defeat the portion. Portion drafts get their own externalProductID suffix (usda-fndds:<id>:<portion>) so caches never mix serving bases.
8. Bundle size: portions for 5k foods. Cap 12 stored per food, labels <= 60 chars; report the delta.
9. Packaged ranking: demoting "100 g"/whole-container rows must be a sort key (stable order within groups), never a filter, and a result list made only of 100 g rows must remain.
10. Per-serving math in the app: per100g * grams/100 computed once when the draft is built; round-trip with NutritionMath must not double-scale.

## Fix 3: chain items (schema/prompt + server lookup + app)
Ways it could fail:
1. Hallucinated chain from a generic food: lookup only runs when restaurant resolves to one of the 13 bundled chains AND the menu item matches exact-ish (all tokens present, at most one extra word, unique best). Otherwise nothing changes.
2. A model that tags only some components of a chain item, or tags a side from the same chain separately: foods are grouped by (restaurant, menuItem); an unmatched group stays as generic foods.
3. Ambiguous items ("Grilled Chicken" matching Sandwich/Club/Nuggets): ties between different names return no match. Single-word items only match exact names.
4. Chain row without grams (Starbucks Grande 16 fl oz): the app must log 1 serving with no gram claim; canLogByGrams false, quantity mode servings, no "no gram weight" note.
5. Missing per-serving nutrients in the menu row: requiredReviewNutrients are carried so the draft opens review rather than logging zeros.
6. Alternates lost: generic components stay reachable through Change food; if the chain row is replaced, the generic draft goes through the normal replaceFood path.
7. Old app with a collapsed entry: match source is the chain, not usdaFNDDS; old decoder drops it (try?) and falls back to local search by name. Works, no crash.
8. Prompt rewording lets the model invent nutrients: schema still has no nutrient fields; chain values come only from the bundled table.
9. Cached draft collision: chain drafts use externalProductID restaurant:<id>; they are never saved over FNDDS cache entries.
10. Logo not visible but model still fills restaurant: prompt says null unless a logo, cup/packaging, or the chain's distinctive presentation is visible; server additionally needs the table hit.
