// The result markup, shared by the prerendered default and the browser so the two cannot drift apart.
import { findOrders, type ChainData, type Order, type Query } from './orders';

export const firstPage = 6;

// The ampersand goes first so later entities are not escaped twice.
export const escapeHTML = (text: string) => text
	.replaceAll('&', '&amp;')
	.replaceAll('<', '&lt;')
	.replaceAll('>', '&gt;')
	.replaceAll('"', '&quot;')
	.replaceAll("'", '&#39;');

const decimals = new Intl.NumberFormat('en-US', { maximumFractionDigits: 1 });

export const count = (value: number | null) => (value === null ? 'not listed' : decimals.format(value));

const grams = (value: number | null) => (value === null ? 'not listed' : `${count(value)} g`);

export const readDate = (date: string) => new Date(`${date}T00:00:00Z`)
	.toLocaleDateString('en-US', { year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' });

// Sources old enough that the visitor should know before trusting them.
const sourceNotes = new Map([
	['burgerKing', 'This Burger King table is from November 2022, so items and numbers may have changed.'],
]);

const misses = ({ caloriesOver, proteinShort }: Order) => [
	...(caloriesOver > 0 ? [`${count(caloriesOver)} calories over`] : []),
	...(proteinShort > 0 ? [`${count(proteinShort)} g protein short`] : []),
].join(', ');

const more = ({ more: others, main }: Order, food: boolean) => {
	const what = food ? `with ${main}` : `of ${main}`;
	const kind = food ? 'order' : 'version';

	return others === 1 ? `1 other ${kind} ${what} also fits.` : `${count(others)} other ${kind}s ${what} also fit.`;
};

// A lone item is already named by the title, so its line gives the size, or the count when the table has no size.
const part = ({ count: times, name, serving }: Order['lines'][number], alone: boolean) => {
	if (!alone) return `${times} × ${escapeHTML(name)}, ${escapeHTML(serving)}`;

	if (serving === '1 item') return times === 1 ? '1 item' : `${times} items`;

	if (serving === 'Size not listed') return serving;

	return `${times} × ${escapeHTML(serving)}`;
};

const parts = ({ title, lines }: Order) => lines
	.map((line) => `<li>${part(line, lines.length === 1 && line.name === title)}</li>`)
	.join('');

// A size ending such as "- Small" wraps as one piece, so no line starts with the hyphen.
const keepSize = (title: string) => title.replace(/ - (?=(?:Kids|Small|Medium|Large)\b)/g, '\u00a0-\u00a0');

const orderItem = (order: Order, fits: boolean, food: boolean) => `<li class="finder-order" tabindex="-1">
<h3>${escapeHTML(keepSize(order.title))}</h3>
<p class="finder-order__numbers"><span><strong>${count(order.calories)}</strong> calories</span> ${
	order.protein === null ? '<span>protein not listed</span>' : `<span><strong>${grams(order.protein)}</strong> protein</span>`
}</p>
<p class="finder-order__extra">Carbs ${grams(order.carbs)}, fat ${grams(order.fat)}</p>
${fits ? '' : `<p class="finder-order__miss">${misses(order)}</p>`}
<ul class="finder-order__parts">${parts(order)}</ul>
${order.more > 0 ? `<p class="finder-order__more">${escapeHTML(more(order, food))}</p>` : ''}
</li>`;

const note = (data: ChainData) => (
	sourceNotes.has(data.id) ? `<p class="finder__note">${sourceNotes.get(data.id)}</p>` : ''
);

const source = (data: ChainData) => `<p class="finder__source">Source: <a href="${escapeHTML(data.sourceURL)}">${escapeHTML(data.sourceName)}</a>. Read on ${readDate(data.retrievedAt)}.</p>`;

export interface View {
	html: string;
	/** One or two sentences for screen readers, in place of the whole list. */
	summary: string;
}

export function message(text: string): View {
	return { html: `<p class="finder__message">${escapeHTML(text)}</p>`, summary: text };
}

export function view(data: ChainData, query: Query, expanded = false): View {
	const { fits, orders } = findOrders(data, query);
	const food = query.mode === 'food';
	const noun = food ? 'orders' : 'drinks';

	if (orders.length === 0) {
		const empty = `The ${data.chain} menu table lists no ${food ? 'food' : 'drinks'}. Pick ${food ? 'Drinks' : 'Food'} or another restaurant.`;

		return { html: `${note(data)}${message(empty).html}${source(data)}`, summary: empty };
	}

	const limit = `${count(query.maxCalories)} calories${query.minProtein ? ` with ${count(query.minProtein)} g of protein or more` : ''}`;
	const nothing = `No ${data.chain} ${food ? 'order built from its menu table' : 'drink in its menu table'} fits ${limit}. These come closest.`;
	const shown = expanded ? orders : orders.slice(0, firstPage);
	const rest = orders.length - shown.length;
	const [first] = orders;
	const lead = `${first.title}, ${count(first.calories)} calories, ${grams(first.protein)} protein.`;

	return {
		html: `${note(data)}<h2>${fits ? `${escapeHTML(data.chain)} ${noun} that fit` : 'Closest to your limits'}</h2>
${fits ? '' : `<p class="finder__message">${escapeHTML(nothing)}</p>`}
<ol class="finder__list">${shown.map((order) => orderItem(order, fits, food)).join('')}</ol>
${rest > 0 ? `<button type="button" class="button finder__show-more" data-more disabled>Show ${rest} more</button>` : ''}
${source(data)}`,
		summary: fits
			? `${orders.length} ${orders.length === 1 ? noun.slice(0, -1) : noun} at ${data.chain}. First: ${lead}`
			: `${nothing} First: ${lead}`,
	};
}
