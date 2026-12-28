// What each menu row is, for the order finder. The numbers stay in worker/usda-proxy.
//
// To add a chain: add it to `chainEntries` in worker/usda-proxy, then add its rules to `chainRules` below.
// The first matching rule wins. A row that matches none fails `bun test` and the build, so list what a
// chain sells and do not add a catch-all.

/**
 * `extra` is a sauce, dressing, topping, or ingredient. `excluded` is alcohol, catering and family sizes,
 * shake bases, and other things nobody orders alone.
 */
export type Kind = 'main' | 'side' | 'drink' | 'dessert' | 'extra' | 'excluded';

/** The number is the most pieces per order, for mains sold by the piece. */
type Rule = readonly [kind: Kind, pattern: RegExp, max?: number];

const chainRules = new Map<string, readonly Rule[]>([
	['chickFilA', [
		['excluded', /^30 ct|^10 ct Chick-fil-A Chick-n-Strips|Gallon|Bag of Ice/],
		['side', /Waffle Potato|Apple Sauce|^(Small |Large )?Hash Browns$|Fruit Cup|Parfait|Mac & Cheese|Soup/],
		['side', /^(Buttery Biscuit|Breakfast Breads|English Muffin|4 ct Mini Yeast Rolls|Side Salad|Kale Crunch Side)$/],
		['extra', /(Sauce|Dressing|Syrup)$/],
		['drink', /Lemonade|Iced Tea|Frosted|Milkshake|Float|Coffee|Cold Brew|Coca-Cola|Dr Pepper|Sunjoy/],
		['drink', /Sweet Tea|Unsweet Tea|Sprite|Simply Orange|Water|Juice|Milk$/],
		['dessert', /Cookie|Brownie|Icedream/],
		['main', /Minis|Burrito|Bowl|Biscuit|Muffin|Egg White Grill|Sandwich|Club|Nuggets|Strips|Wrap|Salad/],
	]],
	['mcdonalds', [
		['excluded', /40 Piece/],
		['extra', /Sauce|Dip$|Packet|^Honey$/],
		['drink', /Shake|Coffee|Coca-Cola|Cappuccino|Latte|Tea|Hi-C|Sprite|Dr Pepper|Diet Coke/],
		['dessert', /McFlurry|Cone|Sundae|Cookie|Pie$/],
		['side', /Fries|^Hash Browns$|Apple Slices|^Bagel \(plain\)$/],
		['main', /Big Mac|burger|Quarter Pounder|McDouble|Daily Double|McCrispy|Filet-O-Fish|McChicken|McNuggets/],
		['main', /McGriddles|McMuffin|Biscuit|Bagel|Hotcakes|Big Breakfast|Burrito|Oatmeal|McRib/],
	]],
	['chipotle', [
		['side', /^(Chips|Mandarins|Blueberries)/],
		['drink', /Root Beer|Coca|Coke|Pibb|Sprite|Fanta|Lemonade|Powerade|Mello|Blue Sky|Tea|Tractor/],
		['drink', /Milk|Juice|Pepsi|Dew|Sierra Mist|Brisk|Dr\. Pepper|Crush|Sobe/],
		['extra', /Tortilla|Rice|Beans|Fajita|Barbacoa|Chicken|Carnitas|Steak|Sofritas|Salsa|Cheese/],
		['extra', /Sour Cream|Guacamole|Queso|Supergreens|Lettuce|Vinaigrette/],
	]],
	['starbucks', [
		['dessert', /Muffin|Chocolate Croissant|Cake Pop|Loaf/],
		['side', /^Butter Croissant$/],
		['main', /Egg Bites|Sandwich|Protein Box|Wrap/],
		['drink', /Americano|Macchiato|Cappuccino|Flat White|Latte|Pink Drink|Cold Brew|Mocha|Espresso|Refresher/],
	]],
	['tacoBell', [
		['excluded', /Flybird|Sangria/],
		['extra', /^Vanilla Creamer$|Packet$/],
		['drink', /Energy|Refresca|Coffee|Limonada|Water|Juice/],
		['dessert', /Empanada|Cinnamon Twists/],
		['side', /Nacho Fries$|Jalapeño Fries|^Black Beans|^Chips and|Pintos|^Hash Brown$|Fiesta Potatoes/],
		['side', /^Cheesy Roll Up/],
		['main', /Taco(?! Salad)/, 4],
		['main', /Burrito|Sliders|Chalupa|Strips|Bowl|Quesadilla|Gordita|Flatbread|Crunchwrap|Pizza|Stacker/],
		['main', /Nachos|Griller|Crunchadilla|Roll Up|Dipper|Salad/],
	]],
	['pandaExpress', [
		['extra', /Sauce$|Hot Mustard/],
		['drink', /Juice|Water|Barq|Coca|Coke|Dr Pepper|Fanta|Tea|Hi-C|Mello|Lemonade|POWERade|Sprite|Vitaminwater/],
		['dessert', /Fortune/],
		['side', /Chow Mein|Chow Fun|Fried Rice|Steamed Rice|Super Greens|Egg Roll|Potsticker|Rangoon|Spring Roll/],
		['side', /Soup|Apple Crisps/],
		['main', /Tofu|Chicken|Beef|Steak|Shrimp/],
	]],
	['burgerKing', [
		['extra', /Dressing|Vinaigrette|Packet|Dipping Sauce|^Breakfast Syrup/],
		['drink', /Milk|Juice|Frozen Coke|Coffee|Shake$/],
		['dessert', /Soft Serve|Sundae Pie/],
		['side', /Onion Rings|French Fries|Hash Browns|Applesauce|Oatmeal|French Toast Sticks/],
		['main', /Whopper|burger|Sandwich|Chicken Jr|Nuggets|Chicken Fries|Biscuit|Burrito|Platter/],
	]],
	['popeyes', [
		['drink', /Coffee|Orange Juice|Coke|Sprite|Fanta|Mountain Dew|Pepsi|Dr Pepper|Lemonade|Tea$/],
		['extra', /^(Jalapeño|Bayou Buffalo|Boldbq|Blackened Ranch|Buttermilk Ranch|Mardi Gras Mustard)$/],
		['extra', /^(Sweet Heat|Wild Honey Mustard|Cocktail Sauce|Cajun Gravy)$/],
		['dessert', /Pie$/],
		['side', /Fries|Mac & Cheese|Mashed|Red Beans|Coleslaw|Cajun Rice|Hash Rounds|^Biscuit$/],
		['main', /^Wing \(Each\)$|^Tender - Classic$/, 6],
		['main', /^Leg (\(Each\)|- Classic)$/, 4],
		['main', /^Thigh \(Each\)$/, 3],
		['main', /^Breast \(Each\)$/, 2],
		['main', /Tenders|Wings|Shrimp|Sandwich|Biscuit|Wrap/],
	]],
	['raisingCanes', [
		['extra', /Cane's Sauce|Honey Mustard/],
		['side', /Fries|Texas Toast|Coleslaw/],
		['main', /^Chicken Finger$/, 6],
		['main', /Chicken Sandwich|Combo/],
		['drink', /Tea|Lemonade|^Half|Barq|Crush|Pepsi|Pibb|Powerade|Sprite|Starry|Tropicana|Apple Juice|Milk/],
	]],
	['fiveGuys', [
		['excluded', /Shake Base/],
		['side', /Fries/],
		['drink', /(Chocolate Milk|Low Fat Milk|Juice|Juice Blend)$/],
		['extra', /Bacon|Patty|Hot Dog|Bun|Sauce|Cheese|Peppers|Mushrooms|Ketchup|Lettuce|Mayonnaise|Mustard/],
		['extra', /Onions|Pickles|Relish|Tomatoes|Whipped Cream|Marinade|Chocolate|Coffee|Oreo|Peanut|Caramel/],
		['extra', /Strawberry|Malt Vinegar|Eggs|Oil|Lemons/],
	]],
	['dunkin', [
		['excluded', /Box 'O Joe/],
		['extra', /Cream Cheese Spread|Butter Packet|Butter Spread|Avocado Spread/],
		['drink', /(Small|Medium|Large)$|Espresso|Latte|Rockstar/],
		['main', /Wake.?Up Wrap/, 2],
		['main', /Sandwich| on (a |an )?(Plain |English)|on (a )?Croissant|Grilled Cheese|Kolache|Omelet Bites|Toast$/],
		['main', /Loaded Hash Browns|Croissant Stuffer|Biscuit, |(Chicken|Sausage) Biscuit|Tuna/],
		['side', /^(Hash Browns|English Muffin|Biscuit|Plain Butter Croissant|White Cheddar Bagel Twist)$/],
		['side', /Snackin' Bacon|Bagel$|Stuffed Bagel Minis/],
		['dessert', /Donut|Munchkin|Muffin$|Fritter|Stick$|Bismark|Long John|Éclair|Coffee Roll|Apple Pie|Cruller/],
	]],
	['dominos', [
		['main', /Pizza \(/, 4],
		['main', /Wings|Boneless Chicken|Loaded Chicken/, 2],
		['main', /Sandwich|Salad/],
		['dessert', /Brownie|Cinnamon Bread Twists/],
		['side', /Bread Twists|Cheesy Bread|Bread Bites/],
	]],
	['panera', [
		['excluded', /24 Count|2 containers/],
		['extra', /Spread|^Honey Pecan$|^Sauce -|Dressing|Vinaigrette|Topping|Syrup|\b[Pp]ump\b|Shot|Sweetener|Sugar/],
		['extra', /Half & Half|Cold Foam$|Substitute|^Egg Whites$|^Scrambled Egg$|White Icing|(Bread|Breakfast) Portion/],
		['extra', /Sourdough Soup Bowl|Pickle Spear/],
		['drink', /fl oz|Frozen Java|Smoothie|Latte|Coffee|Tea\b|Coke|Water|juice|Milk|Espresso|Hot Chocolate|OJ/i],
		['side', /Asiago Croissant Twist|Cup$|^Vegetarian Autumn Squash Soup -$/],
		['dessert', /Cookie|Brownie|Muffin|Muffie|Pastry|Scone|Cinnamon Roll|Macaroon/],
		['main', / on |Sandwich|Wrap|Salad|Bowl|Stack|Souffle|Benny|Stuffer|Half|Whole(?! Grain)/],
		['main', /^(Broccoli Cheddar|Mac & Cheese) -$|^Vegetarian Creamy Tomato with$/],
		['side', /Bagel|Artisan Ciabatta|Focaccia$|Loaf$|Sourdough$|Baguette|Miche$|Italian Style Roll$|Lahvash$/],
		['side', /^Side - |^Banana$|Fruit Cup|Greek Yogurt|Hard Boiled Eggs/],
	]],
	['dutchBros', [
		['extra', /^(Soft Top|.+ Drizzle|.+ Espresso)$/],
		['main', /(Sandwich|Cheese Wrap)$/],
		['side', /^(Maple Waffle|Cheesy Hash Brown Duo)$/],
		['dessert', /^(Banana Bread|Coffee Cake)$|Muffin|Cake Pop/],
		['drink', /( (Hot|Iced|Blended|Toasted)|^Plain Blended Rebel)( - (Kids|Small|Medium|Large))?( \(Seasonal\))?$/],
	]],
]);

export function kindOf(chainId: string, name: string): { kind: Kind; max?: number } | undefined {
	const rule = chainRules.get(chainId)?.find(([, pattern]) => pattern.test(name));

	return rule && { kind: rule[0], max: rule[2] };
}

// Rows whose name the source table split, garbled, or misspaced, as [name, serving].
const relabels = new Map<string, readonly [string, string]>([
	['Broccoli Cheddar -', ['Broccoli Cheddar Soup - Bowl', '1 1/2 Cups']],
	['Mac & Cheese -', ['Mac & Cheese - Bread Bowl', '1 Bread bowl with mac & cheese']],
	['Vegetarian Creamy Tomato with', ['Vegetarian Creamy Tomato Soup - Bread Bowl', '1 Bread bowl with soup']],
	['Vegetarian Autumn Squash Soup -', ['Vegetarian Autumn Squash Soup - Cup', '1 Cup']],
	['Market Bowl -All-In Veggie - Whole', ['Market Bowl - All-In Veggie - Whole', '1 Bowl']],
	['Matcha Iced Latte with Skim', ['Matcha Iced Latte with Skim Milk - Medium', 'Medium']],
	['TajínTaco', ['Tajín Taco', '1 item']],
	['Signature Hot Chocolate', ['Signature Hot Chocolate - 16 fl oz', '16 fl oz (473 mL)']],
	...['16', '20'].map((size) => [
		`Cafe Blend Dark Roast Coffee (- ${size} fl oz ${size} fl oz (${size === '16' ? 473 : 591} mL))`,
		[`Cafe Blend Dark Roast Coffee - ${size} fl oz`, `${size} fl oz`],
	] as const),
]);

const squash = (text: string) => text.replace(/\s+/g, ' ').trim();

export function label(name: string, serving: string): readonly [name: string, serving: string] {
	const clean = squash(name);

	return relabels.get(clean) ?? [clean, squash(serving)];
}

// Size and variant spellings to drop, so one item cannot fill the list with copies of itself.
const variants = [
	/\s*\((?!plain)(?:[^()]|\([^()]*\))*\)/g,
	// A " - Size" ending goes before the add-in rule, which looks for the cup type at the end of the name.
	/ - (Kids|Small|Medium|Large)$/,
	// Add-ins go, but the cup type stays ("Americano w/ Cream Hot" is a hot Americano), and so does a
	// sugar-free flavor, which names a different drink.
	/ w\/(?! Sugar Free).*?(?= (?:Hot|Iced|Blended)$|$)/,
	/^(\d+ [Cc]t |Small |Medium |Large |Cup of |Bowl of |Chick-fil-A )+/,
	/ ?-\s*(Half|Whole|Bread Bowl|Bowl|Cup)\b.*$/,
	/ ?-\s*(Value Menu|Beef|Chicken|Steak|Bacon|Sausage|Sausage Patty|Slow Roasted Chicken|Classic|Spicy)$/,
	/ - (Nacho Cheese|Avocado Ranch|Creamy Chipotle Sauce|no hash browns?|no ice)$/,
	/\s*-\s*$/,
	/([\s-]+(Extra Large|Large|Medium|Small|Regular|Kid's|\d+ ?(pc|piece)\.?|[\d.]+ ?(fl )?oz( can| bottle)?))+$/i,
];

const namedGroups = new Map([['Chick-fil-A Grilled Chicken Club Sandwich', 'Grilled Chicken Club']]);

export function groupOf(kind: Kind, name: string): string {
	// Milk and add-in choices are one drink, but "with Cheese" is a different burger.
	const base = kind === 'drink' ? name.replace(/ with .*$/i, '') : name;

	return namedGroups.get(name) ?? variants.reduce((text, variant) => text.replace(variant, ''), base).trim();
}
