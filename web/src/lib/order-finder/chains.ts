// Build-time only: turns the menu tables the food search worker serves into the compact data one chain's
// page loads. Nothing here is a second copy of the numbers.
import { chainEntries, type ChainMenu, type MenuRow } from '../../../../worker/usda-proxy/src/foodSources/restaurantMenuData';
import { chipotleBuild, fiveGuysBurgers, type Lookup } from './builds';
import { groupOf, kindOf, label } from './kinds';
import type { ChainData, Item } from './orders';

export const chainIds = chainEntries.map(({ id }) => id);

const toItem = ([name, serving, , calories, protein, carbs, fat]: MenuRow): Item => (
	[...label(name, serving), calories, protein, carbs, fat]
);

export function toChainData(id: string, menu: ChainMenu): ChainData {
	const sold = { main: new Map<string, Item>(), side: new Map<string, Item>(), drink: new Map<string, Item>() };
	const rows = new Map<string, Item>();
	const unknown: string[] = [];

	for (const row of menu.items) {
		const rule = kindOf(id, row[0]);

		if (!rule) {
			unknown.push(row[0]);
			continue;
		}

		const item = toItem(row);
		rows.set(row[0], item);

		if (rule.kind !== 'main' && rule.kind !== 'side' && rule.kind !== 'drink') continue;
		const group = groupOf(rule.kind, item[0]);
		// A table can list one item twice ("Nuggets" and "8 ct Nuggets"). Keep the fuller name.
		const key = JSON.stringify([group, ...row.slice(1, 12)]);
		const listed = sold[rule.kind].get(key);

		if (listed && listed[0].length >= item[0].length) continue;
		const [name, serving, calories, protein, carbs, fat] = item;

		const full: Item = rule.max
			? [name, serving, calories, protein, carbs, fat, group, rule.max]
			: group === name ? item : [name, serving, calories, protein, carbs, fat, group];

		sold[rule.kind].set(key, full);
	}

	if (unknown.length > 0) {
		throw new Error(`Add order finder kinds for ${id}: ${unknown.join('; ')}`);
	}

	const lookup: Lookup = (name) => {
		const item = rows.get(name);

		if (!item) throw new Error(`${id} has no menu row "${name}"`);

		return item;
	};

	const data: ChainData = {
		id,
		chain: menu.chain,
		sourceName: menu.sourceName,
		sourceURL: menu.sourceURL,
		retrievedAt: menu.retrievedAt,
		main: [...sold.main.values(), ...(id === 'fiveGuys' ? fiveGuysBurgers(lookup) : [])],
		side: [...sold.side.values()],
		drink: [...sold.drink.values()],
	};

	return id === 'chipotle' ? { ...data, build: chipotleBuild(lookup) } : data;
}

export function chainData(id: string): ChainData {
	const entry = chainEntries.find((chain) => chain.id === id);

	if (!entry) throw new Error(`Unknown chain "${id}"`);

	return toChainData(id, entry.menu);
}
