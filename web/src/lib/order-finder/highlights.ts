// Build-time picks for the static sections of the order finder page. They follow stated rules, so a
// menu update changes them without anyone choosing items.
import { findOrders, type ChainData, type Item, type Order } from './orders';

export interface ChainBest {
	data: ChainData;
	order: Order;
}

/** Each chain's food order with the most protein at 500 calories or less, highest protein first. */
export function mostProtein(chains: readonly ChainData[]): ChainBest[] {
	return chains
		.flatMap((data) => {
			const { fits, orders } = findOrders(data, { maxCalories: 500, mode: 'food', sort: 'protein' });

			return fits ? [{ data, order: orders[0] }] : [];
		})
		.sort((a, b) => (b.order.protein ?? -1) - (a.order.protein ?? -1) || (a.order.calories ?? 0) - (b.order.calories ?? 0));
}

export const drinkLimit = 200;

type Style = readonly [label: string, pattern: RegExp];

export const starbucksStyles: readonly Style[] = [
	['Latte', /^(?!Chai).*Latte/],
	['Cold brew', /Cold Brew/],
	['Shaken espresso', /Shaken Espresso/],
	['Americano', /Americano/],
	['Cappuccino', /Cappuccino/],
	['Flat white', /Flat White/],
	['Refresher', /Refresher|Pink Drink/],
	['Chai', /Chai/],
];

export const dutchBrosStyles: readonly Style[] = [
	['Latte', /^(?!.*Chai).*Latte/],
	['Cold brew', /Cold Brew/],
	['Mocha', /^(?!.*(Protein|Cold Brew|Freeze)).*Mocha/],
	['Americano', /Americano/],
	['Chai', /Chai/],
	['Rebel energy', /Rebel/],
	['Lemonade', /^(?!.*Boba).*Lemonade/],
	['Tea', / Tea /],
];

// Drinks without a printed volume sort as the smallest.
const ounces = ([, serving]: Item) => Number(/(\d+) fl oz/.exec(serving)?.[1] ?? 0);

const extraSizes = /\(Seasonal\)/;

/**
 * For each style, every drink of that style counts once, in its largest size at the limit or under.
 * The pick is the one with the most protein, then the fewest calories.
 */
export function lowCalorieDrinks(data: ChainData, styles: readonly Style[]): { label: string; drink: Item }[] {
	const largest = new Map<string, Item>();

	for (const drink of data.drink) {
		const [name, serving, calories] = drink;

		if (calories === null || calories > drinkLimit || extraSizes.test(name) || serving.startsWith('Kids')) continue;
		const listed = largest.get(name);

		if (!listed || ounces(drink) > ounces(listed)) largest.set(name, drink);
	}

	return styles.flatMap(([label, pattern]) => {
		const [drink] = [...largest.values()]
			.filter(([name]) => pattern.test(name))
			.sort((a, b) => (b[3] ?? -1) - (a[3] ?? -1) || (a[2] ?? 0) - (b[2] ?? 0));

		return drink ? [{ label, drink }] : [];
	});
}
