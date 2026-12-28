// Pure order matching. It runs in the browser on one chain's data, so it imports nothing.

export type Item = readonly [
	name: string,
	serving: string,
	calories: number | null,
	protein: number | null,
	carbs: number | null,
	fat: number | null,
	/** Shared by size and variant spellings of one menu item. Defaults to the name. */
	group?: string,
	/** Most pieces per order, for items sold by the piece. */
	max?: number,
];

export type Part = readonly [item: Item, count: number];

/** Build-your-own menus: one format times one pick per slot. The first slot is the protein. */
export interface Build {
	formats: readonly { name: string; base: Part | null }[];
	slots: readonly (readonly (Item | null)[])[];
}

export interface ChainData {
	id: string;
	chain: string;
	sourceName: string;
	sourceURL: string;
	retrievedAt: string;
	main: readonly Item[];
	side: readonly Item[];
	drink: readonly Item[];
	build?: Build;
}

export interface Query {
	maxCalories: number;
	minProtein?: number;
	mode: 'food' | 'drinks';
	sort: 'protein' | 'calories';
}

export interface Nutrients {
	calories: number | null;
	protein: number | null;
	carbs: number | null;
	fat: number | null;
}

export interface Line extends Nutrients {
	name: string;
	serving: string;
	count: number;
}

export interface Order extends Nutrients {
	/** The main item or build protein this order is grouped under. */
	main: string;
	title: string;
	lines: Line[];
	/** Other fitting orders of the same main that are not listed. */
	more: number;
	caloriesOver: number;
	proteinShort: number;
}

export interface Result {
	/** False when the orders listed are only the closest ones. */
	fits: boolean;
	orders: Order[];
}

const perMain = 2;

const closestCount = 3;

// Any unknown part makes the total unknown. Rounding removes binary noise from decimal table values.
const add = (total: number | null, value: number | null, count: number) => (
	total === null || value === null ? null : Math.round((total + value * count) * 100) / 100
);

export function totals(parts: readonly Part[]): Nutrients {
	const sum: Nutrients = { calories: 0, protein: 0, carbs: 0, fat: 0 };

	for (const [item, count] of parts) {
		sum.calories = add(sum.calories, item[2], count);
		sum.protein = add(sum.protein, item[3], count);
		sum.carbs = add(sum.carbs, item[4], count);
		sum.fat = add(sum.fat, item[5], count);
	}

	return sum;
}

interface Candidate extends Nutrients {
	calories: number;
	main: string;
	label: string | null;
	parts: readonly Part[];
	caloriesOver: number;
	proteinShort: number;
	miss: number;
	position: number;
}

type Visit = (main: string, parts: readonly Part[], label: string | null) => void;

function visitItems(data: ChainData, mode: Query['mode'], visit: Visit) {
	if (mode === 'drinks') {
		for (const drink of data.drink) visit(drink[6] ?? drink[0], [[drink, 1]], null);

		return;
	}

	for (const main of data.main) {
		const group = main[6] ?? main[0];

		for (let count = 1; count <= (main[7] ?? 1); count++) visit(group, [[main, count]], null);

		for (const side of data.side) visit(group, [[main, 1], [side, 1]], null);
	}
}

function visitBuilds({ formats, slots }: Build, visit: Visit) {
	const [proteins, ...extras] = slots;
	const parts: Part[] = [];

	const fill = (slot: number, main: string, label: string) => {
		if (slot === extras.length) {
			visit(main, parts, label);

			return;
		}

		for (const item of extras[slot]) {
			if (item) parts.push([item, 1]);
			fill(slot + 1, main, label);

			if (item) parts.pop();
		}
	};

	for (const protein of proteins) {
		if (!protein) continue;

		for (const { name, base } of formats) {
			parts.length = 0;

			if (base) parts.push(base);
			parts.push([protein, 1]);
			fill(0, protein[0], `${protein[0]} ${name}`);
		}
	}
}

type Score = Pick<Candidate, 'calories' | 'protein'>;

const byProtein = (a: Score, b: Score) => (b.protein ?? -1) - (a.protein ?? -1) || a.calories - b.calories;

const byCalories = (a: Score, b: Score) => a.calories - b.calories || (b.protein ?? -1) - (a.protein ?? -1);

// Two orders with the same calories and protein look alike to the visitor, so only the first is kept.
function keep(best: Candidate[], candidate: Candidate, compare: (a: Candidate, b: Candidate) => number) {
	if (best.some((other) => other.calories === candidate.calories && other.protein === candidate.protein)) return;
	const worse = best.findIndex((other) => compare(candidate, other) < 0);
	best.splice(worse < 0 ? best.length : worse, 0, candidate);

	if (best.length > perMain) best.pop();
}

const line = ([item, count]: Part): Line => ({
	name: item[0],
	serving: item[1],
	count,
	calories: item[2],
	protein: item[3],
	carbs: item[4],
	fat: item[5],
});

const title = (parts: readonly Part[]) => parts
	.map(([item, count]) => (count > 1 ? `${count} × ${item[0]}` : item[0]))
	.join(' + ');

function toOrder(candidate: Candidate, more: number): Order {
	const { main, label, parts, calories, protein, carbs, fat, caloriesOver, proteinShort } = candidate;

	return {
		main,
		title: label ?? title(parts),
		lines: parts.map(line),
		calories,
		protein,
		carbs,
		fat,
		more,
		caloriesOver,
		proteinShort,
	};
}

export function findOrders(data: ChainData, { maxCalories, minProtein = 0, mode, sort }: Query): Result {
	const compare = sort === 'protein' ? byProtein : byCalories;
	const fitting = new Map<string, { best: Candidate[]; count: number }>();
	const closest = new Map<string, Candidate>();
	let position = 0;

	const visit: Visit = (main, parts, label) => {
		const { calories, protein, carbs, fat } = totals(parts);

		if (calories === null || (minProtein > 0 && protein === null)) return;
		const caloriesOver = Math.max(0, calories - maxCalories);
		const proteinShort = Math.max(0, minProtein - (protein ?? 0));
		const miss = caloriesOver / Math.max(1, maxCalories) + proteinShort / Math.max(1, minProtein);
		position++;

		const candidate = (): Candidate => ({
			main,
			label,
			parts: [...parts],
			calories,
			protein,
			carbs,
			fat,
			caloriesOver,
			proteinShort,
			miss,
			position,
		});

		if (miss === 0) {
			const group = fitting.get(main) ?? { best: [], count: 0 };
			group.count++;
			const last = group.best[perMain - 1];

			// Most combinations cannot make the list, so copy their parts only when they can.
			if (!last || compare({ calories, protein }, last) < 0) keep(group.best, candidate(), compare);
			fitting.set(main, group);
		} else if (fitting.size === 0 && miss < (closest.get(main)?.miss ?? Infinity)) {
			closest.set(main, candidate());
		}
	};

	visitItems(data, mode, visit);

	if (mode === 'food' && data.build) visitBuilds(data.build, visit);

	if (fitting.size === 0) {
		const nearest = [...closest.values()]
			.sort((a, b) => a.miss - b.miss || a.position - b.position)
			.slice(0, closestCount);

		return { fits: false, orders: nearest.map((candidate) => toOrder(candidate, 0)) };
	}

	const listed = Array.from(fitting.values()).flatMap(({ best, count }) => (
		best.map((candidate) => ({ candidate, more: count - best.length }))
	));

	listed.sort((a, b) => compare(a.candidate, b.candidate) || a.candidate.position - b.candidate.position);

	return { fits: true, orders: listed.map(({ candidate, more }) => toOrder(candidate, more)) };
}
