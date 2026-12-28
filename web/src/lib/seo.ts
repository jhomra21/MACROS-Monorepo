import { getCollection } from 'astro:content';
import { site } from '../data/site';
import type { JsonObject } from './json';

export const absoluteURL = (path: string) => new URL(path, site.url).href;

export const appStoreURL = () => site.appStore.url;

export const publishedEntries = (collection: 'guides' | 'blog') =>
	getCollection(collection, ({ data }) => !data.draft);

export const dateText = (date: Date) => date.toLocaleDateString('en-US', { year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' });

// Resolves frontmatter `related` references. A typo fails the build; a draft target is skipped, so a draft is never linked.
export async function relatedEntries(related: readonly string[] = []) {
	const all = (await Promise.all([getCollection('guides'), getCollection('blog')])).flat();

	const byReference = new Map(all.map(entry => [`${entry.collection}/${entry.id}`, entry]));

	return related.flatMap(reference => {
		const entry = byReference.get(reference);

		if (!entry) throw new Error(`Unknown related entry "${reference}". Use "guides/<id>" or "blog/<id>".`);

		return entry.data.draft ? [] : [entry];
	});
}

export const pages = {
	'/': {
		title: 'MACROS for iPhone: iOS Macro Tracker',
		description: site.description,
	},
	'/about/': {
		title: 'About MACROS | No-account calorie and macro tracker',
		description: 'Meet MACROS, a calorie counter and macro tracker for iPhone. Keep a food diary on your device, scan barcodes and nutrition labels, and start with no account.',
	},
	'/what-is-macros/': {
		title: 'What is MACROS? An iPhone calorie and macro tracker with no account',
		description: 'MACROS: Nutrition Tracker is an iPhone calorie and macro tracker with no account. See what stays on your phone, what uses the network, and what is free.',
	},
	'/pro/': {
		title: 'MACROS Free vs Pro | Features and prices',
		description: 'Compare what is included free in MACROS with Pro features, and see the monthly, yearly, and lifetime prices.',
	},
	'/support/': {
		title: 'MACROS support | Food diary and macro tracker help',
		description: 'Get help with the MACROS calorie counter and food diary for iPhone. Contact MACROS support about barcode scans, nutrition labels, daily goals, or purchases.',
	},
	'/privacy/': {
		title: 'MACROS privacy | Your iPhone food diary and data',
		description: 'Learn how MACROS stores your food diary on iPhone and handles food search, barcode scans, optional meal photo scanning, sharing, Apple Health, purchases, and website form data.',
	},
	'/terms/': {
		title: 'MACROS terms | Calorie counter and food diary',
		description: 'Read the terms for the MACROS calorie counter and food diary for iPhone, including optional Pro purchases, subscriptions, sharing, and nutrition information.',
	},
	'/guides/': {
		title: 'Macro tracking guides for iPhone | MACROS',
		description: 'Set protein, carb, and fat goals in MACROS for iPhone. Read the calculator math, check the cited nutrition ranges, and follow the steps to save your targets.',
	},
	'/blog/': {
		title: 'MACROS blog | Serving sizes, label calories, and protein',
		description: 'Everyday nutrition questions, answered simply.',
	},
	'/learn/': {
		title: 'Macro tracking guides and nutrition answers | MACROS',
		description: 'Learn how to use MACROS for iPhone with guides kept current with the app, and read blog posts that answer everyday nutrition questions simply.',
	},
	'/tools/serving-size-calculator/': {
		title: 'Serving Size Calculator: Calories in the Whole Package',
		description: 'Whole package = servings × amount per serving: 3 servings × 300 calories = 900 calories, and 8 servings × 3 g protein = 24 g. Works for carbs and fat too.',
	},
	'/tools/low-calorie-high-protein-fast-food/': {
		title: 'Low Calorie, High Protein Fast Food Orders at 14 Chains',
		description: 'Find a low calorie, high protein fast food order at 14 chains, plus low calorie Starbucks and Dutch Bros drinks. Set your calories and protein.',
	},
} as const;

interface PublicPage {
	path: string;
	title: string;
	description: string;
	image?: ImageMetadata;
	lastmod?: string;
}

export async function publicPages(): Promise<PublicPage[]> {
	const [guides, posts] = await Promise.all([publishedEntries('guides'), publishedEntries('blog')]);

	return [
		...Object.keys(pages)
			.filter(path => (path !== '/blog/' || posts.length > 0) && (path !== '/guides/' || guides.length > 0))
			.map(path => ({
				path,
				// SAFETY: path comes directly from Object.keys(pages).
				...pages[path as keyof typeof pages],
			})),
		...[...guides, ...posts].map(entry => ({
			path: `/${entry.collection}/${entry.id}/`,
			lastmod: entry.data.updated.toISOString(),
			title: entry.data.title,
			description: entry.data.description,
			image: entry.data.image,
		})),
	];
}

export const xmlEscape = (value: string) => value.replace(/[<>&"']/g, character => ({
	'<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;', "'": '&apos;',
}[character]!));

export function breadcrumbs(path: string, title: string) {
	const section = path.startsWith('/guides/') ? 'guides' : path.startsWith('/blog/') ? 'blog' : path.startsWith('/tools/') ? 'tools' : undefined;
	const items: { name: string; item: string }[] = [{ name: site.name, item: absoluteURL('/') }];

	if (section && path !== `/${section}/`) {
		items.push({ name: section === 'guides' ? 'Guides' : section === 'blog' ? 'Blog' : 'Tools', item: absoluteURL(section === 'tools' ? '/learn/' : `/${section}/`) });
	}

	items.push({ name: title, item: absoluteURL(path) });

	return {
		'@type': 'BreadcrumbList',
		itemListElement: items.map((item, index) => ({ '@type': 'ListItem', position: index + 1, ...item })),
	};
}

export const servingCalculatorStructuredData: JsonObject = {
	'@type': 'WebApplication',
	name: 'Serving Size Calculator',
	url: absoluteURL('/tools/serving-size-calculator/'),
	applicationCategory: 'HealthApplication',
	isAccessibleForFree: true,
	description: pages['/tools/serving-size-calculator/'].description,
};

export const orderFinderStructuredData: JsonObject = {
	'@type': 'WebApplication',
	name: 'Fast Food Order Finder',
	url: absoluteURL('/tools/low-calorie-high-protein-fast-food/'),
	applicationCategory: 'HealthApplication',
	isAccessibleForFree: true,
	description: pages['/tools/low-calorie-high-protein-fast-food/'].description,
};

export const organizationId = absoluteURL('/#organization');

// Pages that reference the Organization carry the name and URL too, because crawlers do not resolve an @id defined on another page.
export const organizationReference: JsonObject = {
	'@type': 'Organization', '@id': organizationId, name: site.name, url: absoluteURL('/'),
};

// The Apple touch icon is the 180 x 180 app icon, above Google's 112 px logo minimum.
export const organizationStructuredData: JsonObject = {
	...organizationReference,
	logo: absoluteURL('/apple-touch-icon.png'),
	sameAs: [
		site.instagramURL,
		site.tiktokURL,
		site.threadsURL,
		...(site.appStore.live ? [site.appStore.url] : []),
	],
};

const freeOffer: JsonObject = { '@type': 'Offer', name: 'Free', price: '0', priceCurrency: 'USD' };

export const softwareApplicationStructuredData: JsonObject = {
		'@type': 'SoftwareApplication', name: site.fullName, url: site.appStore.url,
		installUrl: site.appStore.url,
		operatingSystem: 'iOS 26+', applicationCategory: 'HealthApplication',
		description: `${site.description} Optional MACROS Pro in-app purchases are available.`,
		offers: [freeOffer],
	};

// Paid offers belong to /pro/ only, the one page that states prices.
export const proStructuredData: JsonObject = {
	...softwareApplicationStructuredData,
	offers: [
		freeOffer,
		...site.proPrices.map(({ name, price, note }) => ({
			'@type': 'Offer', name: `MACROS Pro ${name.toLowerCase()}`, price: price.replace('$', ''), priceCurrency: 'USD', description: note,
		})),
	],
};

export const homeStructuredData: JsonObject[] = [
	...(site.appStore.live ? [softwareApplicationStructuredData] : []),
	organizationStructuredData,
	{ '@type': 'WebSite', name: site.fullName, url: absoluteURL('/'), publisher: { '@id': organizationId } },
	{ '@type': 'FAQPage', mainEntity: site.faq.map(faq => ({
		'@type': 'Question', name: faq.question, acceptedAnswer: { '@type': 'Answer', text: faq.answer },
	})) },
];
