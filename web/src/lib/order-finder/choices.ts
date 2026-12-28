// What a visitor can choose, and how it reads from and writes to the URL query. Pure.
import type { Query } from './orders';

export type Mode = Query['mode'];

export type Sort = Query['sort'];

export interface Choices {
	chain: string;
	mode: Mode;
	/** Raw field text, kept per mode so switching back restores it. */
	calories: Record<Mode, string>;
	protein: string;
	/** Null follows the mode's default. */
	sort: Sort | null;
}

export const defaultChoices = (): Choices => ({
	chain: 'chipotle',
	mode: 'food',
	calories: { food: '500', drinks: '200' },
	protein: '25',
	sort: null,
});

export const calorieChoices: Record<Mode, readonly number[]> = { food: [400, 500, 600, 800], drinks: [50, 100, 200, 300] };

export const proteinChoices: readonly number[] = [0, 20, 30, 40];

const maxCalories = 5000;

const maxProtein = 300;

export const sortOf = ({ mode, sort }: Choices): Sort => sort ?? (mode === 'drinks' ? 'calories' : 'protein');

const calorieValue = (text: string) => {
	const value = Number(text);

	return text.trim() !== '' && value > 0 && value <= maxCalories ? value : null;
};

// An empty protein field asks for no minimum.
const proteinValue = (text: string) => {
	const value = Number(text);

	return value >= 0 && value <= maxProtein ? value : null;
};

export type Parsed = { query: Query } | { problem: string };

/** The query to run, or the sentence that says what to fix. */
export function toQuery(choices: Choices): Parsed {
	const calories = calorieValue(choices.calories[choices.mode]);

	if (calories === null) return { problem: 'Enter a calorie limit from 1 to 5,000.' };
	const protein = choices.mode === 'food' ? proteinValue(choices.protein) : 0;

	if (protein === null) return { problem: 'Enter a protein minimum from 0 to 300 grams.' };

	return { query: { maxCalories: calories, minProtein: protein, mode: choices.mode, sort: sortOf(choices) } };
}

/** Bad values are ignored, so each falls back to its default. */
export function fromSearch(search: string, chains: ReadonlySet<string>): Choices {
	const params = new URLSearchParams(search);
	const choices = defaultChoices();
	const chain = params.get('chain');
	const max = params.get('max');
	const protein = params.get('protein');
	const sort = params.get('sort');

	if (chain !== null && chains.has(chain)) choices.chain = chain;

	if (params.get('type') === 'drinks') choices.mode = 'drinks';

	if (max !== null && calorieValue(max) !== null) choices.calories[choices.mode] = String(Number(max));

	if (protein !== null && protein.trim() !== '' && proteinValue(protein) !== null) {
		choices.protein = String(Number(protein));
	}

	if (sort === 'protein' || sort === 'calories') choices.sort = sort;

	return choices;
}

/** Only what differs from the defaults, so the untouched page keeps its clean address. */
export function toSearch(choices: Choices): string {
	const defaults = defaultChoices();
	const { mode } = choices;
	const params = new URLSearchParams();
	const calories = calorieValue(choices.calories[mode]);
	const protein = proteinValue(choices.protein);

	if (choices.chain !== defaults.chain) params.set('chain', choices.chain);

	if (mode !== defaults.mode) params.set('type', mode);

	if (calories !== null && calories !== Number(defaults.calories[mode])) params.set('max', String(calories));

	if (mode === 'food' && protein !== null && protein !== Number(defaults.protein)) params.set('protein', String(protein));

	if (sortOf(choices) !== sortOf({ ...choices, sort: null })) params.set('sort', sortOf(choices));

	return params.size > 0 ? `?${params}` : '';
}
