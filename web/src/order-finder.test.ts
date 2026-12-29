// Ways the order finder can go wrong:
// 1. A limit is treated as exclusive, so an order exactly at it disappears.
// 2. Totals drift from the sum of the official values of their parts.
// 3. A missing value is read as zero, or a protein claim is made without a protein value.
// 4. A menu update adds a row nobody classified.
// 5. A sauce, dessert, alcohol, or drink shows up as a food order, or food as a drink.
// 6. A popular chain comes back empty, above all the ones that need a built order.
// 7. Nothing fits and the answer is blank, or hides how far off it is.
// 8. One main floods the list, a piece count passes its cap, or equal scores reshuffle.
// 9. A built order breaks the recipe, or a burger is one the chain does not sell.
// 10. The data a page loads loses the chain's source and date.
import { expect, it } from 'bun:test';
import { chainEntries } from '../../worker/usda-proxy/src/foodSources/restaurantMenuData';
import { chainData, toChainData } from './lib/order-finder/chains';
import { kindOf } from './lib/order-finder/kinds';
import { findOrders, type ChainData, type Order, type Query } from './lib/order-finder/orders';

const data = new Map(chainEntries.map(({ id }) => [id, chainData(id)]));

const chain = (id: string) => {
	const found = data.get(id);

	if (!found) throw new Error(`No chain ${id}`);

	return found;
};

const synthetic = (rows: Partial<Pick<ChainData, 'main' | 'side' | 'drink'>>): ChainData => ({
	id: 'test',
	chain: 'Test',
	sourceName: 'Test table',
	sourceURL: 'https://example.com',
	retrievedAt: '2026-01-01',
	main: [],
	side: [],
	drink: [],
	...rows,
});

const food = (maxCalories: number, minProtein = 0, sort: Query['sort'] = 'protein'): Query => (
	{ maxCalories, minProtein, mode: 'food', sort }
);

const titles = (orders: readonly Order[]) => orders.map((order) => order.title);

const sum = (order: Order, key: 'calories' | 'protein' | 'carbs' | 'fat') => order.lines.reduce<number | null>(
	(total, line) => {
		const value = line[key];

		return total === null || value === null ? null : total + value * line.count;
	},
	0,
);

it('includes orders exactly at both limits', () => {
	const menu = synthetic({ main: [['Wrap', '1', 500, 25, 1, 1]] });

	expect(findOrders(menu, food(500, 25))).toMatchObject({ fits: true, orders: [{ title: 'Wrap' }] });
	expect(findOrders(menu, food(499, 25)).fits).toBe(false);
	expect(findOrders(menu, food(500, 26)).fits).toBe(false);
});

it('adds pieces and sides exactly', () => {
	const menu = synthetic({
		main: [['Finger', '1', 130, 12, 5, 6.5, undefined, 3]],
		side: [['Slaw', '1', 90, 1, 10, 4.5]],
	});

	const { orders } = findOrders(menu, food(1000, 0));

	expect(orders[0]).toMatchObject({ title: '3 × Finger', calories: 390, protein: 36, carbs: 15, fat: 19.5 });
	expect(titles(findOrders(menu, food(220)).orders)).toContain('Finger + Slaw');
	expect(orders.every((order) => order.lines.every((line) => line.count <= 3))).toBe(true);
});

it('keeps every real total equal to the sum of its parts', () => {
	for (const menu of data.values()) {
		for (const mode of ['food', 'drinks'] as const) {
			for (const order of findOrders(menu, { maxCalories: 900, minProtein: 0, mode, sort: 'protein' }).orders) {
				for (const key of ['calories', 'protein', 'carbs', 'fat'] as const) {
					const expected = sum(order, key);

					if (expected === null) expect(order[key]).toBeNull();
					else expect(order[key]).toBeCloseTo(expected, 6);
				}
			}
		}
	}
});

it('never guesses a missing value', () => {
	const menu = synthetic({
		main: [
			['No calories', '1', null, 40, 1, 1],
			['No protein', '1', 200, null, 1, 1],
			['No carbs', '1', 300, 20, null, null],
		],
	});

	expect(titles(findOrders(menu, food(500, 1)).orders)).toEqual(['No carbs']);
	expect(findOrders(menu, food(500, 1)).orders[0]).toMatchObject({ carbs: null, fat: null });
	expect(titles(findOrders(menu, food(500, 0)).orders)).toEqual(['No carbs', 'No protein']);
});

it('gives every menu row a kind and fails on one without', () => {
	for (const { id, menu } of chainEntries) {
		expect(menu.items.filter(([name]) => !kindOf(id, name)).map(([name]) => `${id}: ${name}`)).toEqual([]);
	}

	const { menu } = chainEntries[0];
	const unknown = { ...menu, items: [['Mystery Item', '1', 1, 1, 1, 1, 1, 1, 1, 1, 1, 1] as const] };

	expect(() => toChainData('chickFilA', unknown)).toThrow('Mystery Item');
});

it('keeps sauces, desserts, alcohol, and drinks out of food orders', () => {
	const banned = /sauce$|dressing|margarita|sangria(?! .*refresher)|mojito|donut|cookie|brownie|shake base|syrup/i;

	for (const menu of data.values()) {
		const drinks = new Set(menu.drink.map(([name]) => name));

		for (const order of findOrders(menu, food(5000)).orders) {
			for (const line of order.lines) {
				expect(drinks.has(line.name)).toBe(false);

				if (menu.id !== 'chipotle') expect(line.name).not.toMatch(banned);
			}
		}

		expect(menu.drink.filter(([name]) => /flybird|red sangria/i.test(name))).toEqual([]);
	}
});

it('lists only drinks in drinks mode, ignoring protein until it is set', () => {
	const menu = synthetic({ main: [['Wrap', '1', 100, 25, 1, 1]], drink: [['Tea', '1', 0, null, 0, 0], ['Latte', '1', 190, 13, 1, 1]] });
	const query = { maxCalories: 190, mode: 'drinks', sort: 'calories' } as const;

	expect(titles(findOrders(menu, query).orders)).toEqual(['Tea', 'Latte']);
	expect(titles(findOrders(menu, { ...query, minProtein: 10 }).orders)).toEqual(['Latte']);
});

it('finds something at 500 calories in every chain', () => {
	for (const menu of data.values()) {
		const found = (['food', 'drinks'] as const).some(
			(mode) => findOrders(menu, { maxCalories: 500, mode, sort: 'protein' }).fits,
		);

		expect([menu.id, found]).toEqual([menu.id, true]);
	}
});

it('builds real 600 calorie, 25 gram orders for chains with no such single item', () => {
	for (const id of ['chipotle', 'raisingCanes', 'fiveGuys']) {
		const result = findOrders(chain(id), food(600, 25));

		expect([id, result.fits]).toEqual([id, true]);

		for (const order of result.orders) {
			expect(order.calories).toBeLessThanOrEqual(600);
			expect(order.protein).toBeGreaterThanOrEqual(25);
		}
	}
});

it('follows the Chipotle recipe', () => {
	const count = (order: Order, pattern: RegExp) => order.lines
		.filter((line) => pattern.test(line.name)).reduce((total, line) => total + line.count, 0);

	const { orders } = findOrders(chain('chipotle'), food(1500, 0));

	expect(orders.length).toBeGreaterThan(0);

	for (const order of orders) {
		expect(count(order, /^(Barbacoa|Chicken|Carnitas|Steak|Sofritas)$/)).toBe(1);
		expect(count(order, /Salsa/)).toBe(1);
		expect(count(order, /^(Cheese|Sour Cream|Guacamole|Queso)/)).toBeLessThanOrEqual(1);
		expect(count(order, /Rice/)).toBeLessThanOrEqual(1);
		expect(count(order, /Beans/)).toBeLessThanOrEqual(1);
		const expected = order.title.endsWith('Bowl') ? 0 : order.title.endsWith('Burrito') ? 1 : 3;
		expect(count(order, /Tortilla/)).toBe(expected);
	}
});

it('builds only burgers Five Guys sells', () => {
	const burgers = chain('fiveGuys').main;

	expect(burgers).toHaveLength(16);
	expect(burgers.find(([name]) => name === 'Little Hamburger')).toMatchObject({ 2: 542, 3: 23 });
	expect(burgers.find(([name]) => name === 'Cheeseburger')).toMatchObject({ 2: 984 });
	expect(burgers.find(([name]) => name === 'Little Bacon Cheeseburger (no bun)')).toMatchObject({ 2: 442, 3: 25 });
});

it('says what the closest orders miss by when nothing fits', () => {
	const menu = synthetic({ main: [['Big', '1', 700, 40, 1, 1], ['Small', '1', 300, 10, 1, 1]] });
	const result = findOrders(menu, food(400, 30));

	expect(result.fits).toBe(false);
	expect(result.orders).toMatchObject([
		{ title: 'Small', caloriesOver: 0, proteinShort: 20 },
		{ title: 'Big', caloriesOver: 300, proteinShort: 0 },
	]);
});

it('shows two orders per main and counts the rest', () => {
	const menu = synthetic({
		main: [['Sub', '1', 400, 30, 1, 1]],
		side: [['A', '1', 10, 1, 1, 1], ['B', '1', 20, 2, 1, 1], ['C', '1', 30, 3, 1, 1]],
	});

	expect(findOrders(menu, food(500)).orders).toMatchObject([
		{ title: 'Sub + C', more: 2 },
		{ title: 'Sub + B', more: 2 },
	]);
});

it('caps every real main at two orders', () => {
	for (const menu of data.values()) {
		const seen = new Map<string, number>();

		for (const order of findOrders(menu, food(900)).orders) seen.set(order.main, (seen.get(order.main) ?? 0) + 1);

		expect(Math.max(0, ...seen.values())).toBeLessThanOrEqual(2);
	}
});

it('keeps equal scores in menu order', () => {
	const menu = synthetic({ main: [['Second letter', '1', 100, 10, 1, 1], ['First letter', '1', 100, 10, 1, 1]] });

	expect(titles(findOrders(menu, food(500)).orders)).toEqual(['Second letter', 'First letter']);
	expect(titles(findOrders(menu, food(500, 0, 'calories')).orders)).toEqual(['Second letter', 'First letter']);
});

it('carries each chain source and retrieval date', () => {
	for (const { id, menu } of chainEntries) {
		const { chain: name, sourceName, sourceURL, retrievedAt } = menu;

		expect(chain(id)).toMatchObject({ chain: name, sourceName, sourceURL, retrievedAt });
	}
});
