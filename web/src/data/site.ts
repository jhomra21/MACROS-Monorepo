import appAddFoodImage from '../assets/app-images/framed/app-add-food.png';
import appHistoryImage from '../assets/app-images/framed/app-history.png';
import appHomeImage from '../assets/app-images/framed/app-home.png';
import appInsightsImage from '../assets/app-images/framed/app-insights.png';
import appScanDetailsImage from '../assets/app-images/framed/app-scan-details.png';
import appScanReviewImage from '../assets/app-images/framed/app-scan-review.png';
import appSettingsImage from '../assets/app-images/framed/app-settings.png';
import appSharingImage from '../assets/app-images/framed/app-sharing.png';
import appSharingPersonImage from '../assets/app-images/framed/app-sharing-person.png';
import appWidgetsImage from '../assets/app-images/framed/app-widgets.png';
import { siteOrigin } from './origin';
import { appStoreCampaignLink, appStoreLink } from './app-store';
import loggingCrop from '../assets/feature-crops/logging.png';
import scanningCrop from '../assets/feature-crops/scanning.png';
import privacyCrop from '../assets/feature-crops/privacy.png';
import portionCrop from '../assets/feature-crops/portion.png';
import sharingCrop from '../assets/feature-crops/sharing.png';
import widgetsCrop from '../assets/feature-crops/widgets.png';

const socialLinks = [
	{ href: 'https://www.instagram.com/macrosios/', label: 'Instagram' },
	{ href: 'https://www.tiktok.com/@macrosios', label: 'TikTok' },
	{ href: 'https://www.threads.com/@macrosios', label: 'Threads' },
] as const;

const freeFeatures = [
	'Food logging, search, barcode and label scans',
	'5 meal photo scans',
	'Saved foods, meals, and history',
	'Personal widgets: small, medium, and Lock Screen',
	'Daily share card and accepting invites',
	'Goal calculator and weight log',
	'Nutrition writing to Apple Health',
	'One daily reminder',
] as const;

const proPrices = [
	{ name: 'Monthly', price: '$2.99', cadence: 'per month', note: 'No free trial' },
	{ name: 'Yearly', price: '$19.99', cadence: 'per year', note: '7-day free trial' },
	{ name: 'Lifetime', price: '$49.99', cadence: 'one time', note: 'No renewals. One purchase per Apple Account.' },
] as const;

const productFacts = {
	platform: 'iPhone only',
	minimumOS: 'iOS 26 or later',
	account: 'No account is needed to track food.',
	dataLocation: "Food logs, saved foods and meals, goals, body profile, and weight entries stay in the app's protected container on your device.",
	lookups: 'When you search online, search terms go to the MACROS Cloudflare Worker, which queries Open Food Facts and USDA FoodData Central. Barcode numbers go to the same Worker, which queries Open Food Facts. Requests include your IP address. Your food log is not sent for these lookups. If you choose meal photo scanning, a smaller copy of the photo goes through the MACROS service to Google Gemini for an estimate. MACROS does not store meal photos.',
	labelScanning: 'Nutrition label text recognition runs on the iPhone with Apple Vision. The label image is not sent for text recognition.',
	optionalSharing: "Optional sharing is separate from tracking, off by default, and uses a device-generated profile rather than a tracking sign-in. It needs a network connection. Sending an invite requires Pro, and a connection stays active while either person has Pro. For each person, choose Nothing, Macros, or Macros + Foods. Macros sends your display name, optional goals, and today's calories, protein, carbs, fat, and entry count. Macros + Foods also sends today's food names, amounts, calories, protein, carbs, and fat.",
	export: 'Backup export, CSV log export, and backup import require MACROS Pro. You choose where to save or share the exported file.',
	offline: 'On-device logging, saved foods, bundled common foods, and label text recognition work without a network connection. Online food search and barcode lookup need a connection.',
	foodSources: 'Open Food Facts for barcode lookups, and Open Food Facts and USDA FoodData Central for online food searches. A bundled common-food list is also available on-device.',
	free: freeFeatures.join('; '),
	ads: 'The app has no advertising tracker or ads.',
	status: 'Available on the App Store for iPhone.',
} as const;

const fullName = 'MACROS: Nutrition Tracker';
// Official US-English black App Store badge downloaded from Apple on November 23, 2026:
// https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg
// Use only after the listing is available and the account owner has accepted Apple's artwork license.

export const site = {
	name: 'MACROS',
	fullName,
	lockupSubtitle: 'Nutrition Tracker',
	url: siteOrigin,
	tagline: 'An iPhone food diary. No account needed.',
	description: 'MACROS is an iOS macro tracker for iPhone. Log calories and macros, scan food, and keep your diary on your device without an account.',
	appStore: { id: '6767565938', url: appStoreLink, downloadUrl: appStoreCampaignLink('site'), live: true },
	instagramURL: socialLinks[0].href,
	tiktokURL: socialLinks[1].href,
	threadsURL: socialLinks[2].href,
	facts: productFacts,
	supportEmail: 'support@macrosios.com',
	navItems: [
		{ href: '/#why', label: 'Why MACROS', secondary: true },
		{ href: '/pro/', label: 'Pro', secondary: true },
		{ href: '/learn/', label: 'Learn', secondary: false },
		{ href: '/about/', label: 'About', secondary: false },
		{ href: '/support/', label: 'Support', secondary: false },
	],
	footerLinks: [
		{
			heading: 'Product',
			links: [
				{ href: '/#why', label: 'Why MACROS' },
				{ href: '/#showcase', label: 'Screenshots' },
				{ href: '/pro/', label: 'MACROS Pro' },
				{ href: '/#faq', label: 'FAQ' },
			],
		},
		{
			heading: 'Learn',
			links: [
				{ href: '/learn/', label: 'All articles' },
				{ href: '/guides/', label: 'Guides' },
				{ href: '/blog/', label: 'Blog' },
				{ href: '/tools/serving-size-calculator/', label: 'Serving size calculator' },
				{ href: '/tools/low-calorie-high-protein-fast-food/', label: 'Fast food order finder' },
				{ href: '/rss.xml', label: 'RSS feed' },
			],
		},
		{
			heading: 'Company',
			links: [
				{ href: '/about/', label: 'About' },
				{ href: '/what-is-macros/', label: 'What is MACROS' },
				{ href: '/support/', label: 'Support' },
			],
		},
		{
			heading: 'Legal',
			links: [
				{ href: '/privacy/', label: 'Privacy policy' },
				{ href: '/terms/', label: 'Terms of use' },
			],
		},
	],
	socialLinks,
	hero: {
		title: 'Log your food. Get on with your day.',
		lead: 'Your calories and macros, at a glance. No account needed.',
		proof: 'Free food logging and scanning. No ads. No account. 16 MB.',
	},
	appComparison: [
		{
			name: 'MACROS',
			href: 'https://apps.apple.com/us/app/macros-nutrition-tracker/id6767565938',
			barcode: 'Free',
			ads: 'No ads',
			size: '16 MB',
			bar: 4.3,
		},
		{
			name: 'MyFitnessPal',
			href: 'https://apps.apple.com/us/app/myfitnesspal-calorie-counter/id341232718',
			barcode: 'Premium',
			ads: 'Has ads, removed with Premium',
			size: '369.4 MB',
			bar: 100,
		},
		{
			name: 'Lose It!',
			href: 'https://apps.apple.com/us/app/lose-it-calorie-counter/id297368629',
			barcode: 'Premium plan',
			ads: 'Has ads',
			size: '252.7 MB',
			bar: 68.4,
		},
		{
			name: 'Cronometer',
			href: 'https://apps.apple.com/us/app/cronometer-calorie-counter/id1145935738',
			barcode: 'Free',
			ads: 'Has ads, removed with Gold',
			size: '166.9 MB',
			bar: 45.2,
		},
		{
			name: 'MacroFactor',
			href: 'https://apps.apple.com/us/app/macrofactor-macro-tracker/id1553503471',
			barcode: 'Included with subscription',
			ads: 'None listed',
			size: '259.0 MB',
			bar: 70.1,
		},
	],
	features: [
		{
			image: loggingCrop,
			background: '#f2f2f7',
			alt: 'Daily rings showing 1,310 of 2,200 kcal, 95 g protein, 162 g carbs, and 34 g fat.',
			title: 'Open it and start.',
			body: 'Open the app and start your food diary.',
			size: 'wide',
		},
		{
			image: scanningCrop,
			background: '#000000',
			alt: 'Oat Crunch Cereal scan result: 190 kcal, one 40 g serving, and the Log button.',
			title: 'Scan it instead of typing it.',
			body: 'Scan the barcode or nutrition label on the pack.',
			size: 'narrow',
		},
		{
			image: privacyCrop,
			background: '#f2f2f7',
			alt: 'Four food diary entries: protein bar, chicken and rice bowl, plain Greek yogurt cup, and oatmeal with banana, with calories and macros.',
			title: 'Keep your diary on your phone.',
			body: 'Your food log lives on your iPhone. Sharing is your choice.',
			link: { text: 'Your food log lives on your iPhone', href: '/privacy/' },
			size: 'narrow',
		},
		{
			image: portionCrop,
			background: '#202020',
			alt: 'Scan review showing the Servings stepper set to one, 1 cup (40 g) each, 40 g total, and Edit details and Log buttons.',
			title: 'Half the pack? Make it half.',
			body: 'Check your portion before you log it.',
			size: 'wide',
		},
		{
			image: sharingCrop,
			background: '#f2f2f7',
			alt: 'Sharing list with Alex at 1,650 kcal and Sam at 1,420 kcal, with protein, carbs, and fat totals.',
			title: 'Let someone check in.',
			body: 'Invite someone with Pro, or accept their invite for free.',
			size: 'half',
		},
		{
			image: widgetsCrop,
			background: '#bc976d',
			alt: 'Medium personal MACROS Home Screen widget showing 1,310 kcal, 95 g protein, 162 g carbs, and 34 g fat against the iPhone wallpaper.',
			title: 'A glance before dinner.',
			body: 'See your daily totals without opening the app.',
			size: 'half',
		},
	],
	freeFeatures,
	proFeatures: [
		'Unlimited meal photo scanning',
		'Insights beyond 7 days',
		'Sending sharing invites',
		'Shared-person widgets: Home Screen and Lock Screen',
		'Weight trends and Apple Health weight import',
		'Backup export and import',
		'Your choice of ring colors',
		'Widget colors and photo backgrounds',
		'Multiple and smart reminders',
	],
	proPrices,
	plansNote: 'Prices and offers vary by region. Apple confirms the price before you buy.',
	faq: [
		{
			question: 'Do I have to sign up?',
			answer: 'No. You can log food without an account. Optional sharing uses a separate profile.',
		},
		{
			question: 'Can I use it for free?',
			answer: 'Yes. Food logging, search, barcode and label scans, 5 meal photo scans, saved foods, history, personal widgets, and writing nutrition to Apple Health are free. Pro is optional.',
			link: { text: 'Pro is optional', href: '/#plans' },
		},
		{
			question: 'What do I get with Pro?',
			answer: 'Pro adds unlimited meal photo scanning, Insights beyond 7 days, sharing invites, shared-person widgets, weight trends, Apple Health weight import, backup export and import, custom ring colors, widget colors and photo backgrounds, and multiple or smart reminders. Anyone with your invite link can connect and share back for free. Links expire after 7 days unless you revoke them sooner. Connections work while either person has Pro.',
		},
		{
			question: 'What Pro plans are there?',
			answer: 'Pro comes as a monthly plan, a yearly plan with a 7-day free trial for eligible new subscribers, or a lifetime purchase. Current prices are on the Pro page.',
			link: { text: 'Pro page', href: '/pro/' },
		},
		{
			question: 'Can I log food offline?',
			answer: 'Yes, for logging, manual entry, and searching foods on your device. Other food searches and barcode lookups need a connection.',
		},
		{
			question: 'Does anything leave my phone?',
			answer: 'Search terms and barcodes go to the MACROS food-search service. If you choose meal photo scanning, a smaller copy of the photo goes through the MACROS service to Google Gemini for an estimate. MACROS does not store meal photos. Sharing starts off. Turn it on to send your display name, optional goals, and today\'s calories, protein, carbs, fat, and entry count. Choose Nothing, Macros, or Macros + Foods for each person. Shared foods include today\'s names, amounts, and nutrients, never logged times, notes, photos, or barcodes. Foods upload only while someone can see them and are deleted when food sharing stops. Older days are deleted. People see today only.',
			link: { text: 'MACROS food-search service', href: '/privacy/#food-search-and-barcode-lookup' },
		},
	],
	heroShowcase: {
		src: appHomeImage,
		alt: 'MACROS food diary with calorie and macro rings above today\'s meals',
	},
	screenshots: [
		{
			src: appHomeImage,
			alt: 'MACROS dashboard with a full day logged, Food list, macro rings, goals, and streak',
			title: 'Your day so far',
		},
		{
			src: appAddFoodImage,
			alt: 'Food search for greek yogurt with On Device matches and Search Results showing brands beneath food names',
			title: 'Find your usual',
		},
		{
			src: appScanReviewImage,
			alt: 'Oat Crunch Cereal label scan with 190 calories, serving controls, and Edit details and Log buttons in the compact camera card',
			title: 'Check the portion',
		},
		{
			src: appScanDetailsImage,
			alt: 'Oat Crunch Cereal editor expanded inside the camera card with serving fields, a Less button, and Log in the footer',
			title: 'Fix a scan',
		},
		{
			src: appHistoryImage,
			alt: 'History for November 2 with the week selector, daily macro totals, and logged foods',
			title: 'What was lunch yesterday?',
		},
		{
			src: appInsightsImage,
			alt: '30-day Pro Insights with the Weight card aligned with calorie and macro average tiles above the calorie chart',
			title: 'Look back with Pro',
		},
		{
			src: appSharingImage,
			alt: 'Sharing list with Alex and Sam, their daily macro totals, and what each person sees',
			title: 'Check in with your people',
		},
		{
			src: appSharingPersonImage,
			alt: 'Alex’s shared day with macro rings, goals, food entries, and sharing controls',
			title: 'See Alex\'s day',
		},
		{
			src: appWidgetsImage,
			alt: 'iPhone Home Screen with personal small and medium macro widgets and a shared-person widget showing Alex’s macros',
			title: 'Your totals. Alex\'s with Pro.',
		},
		{
			src: appSettingsImage,
			alt: 'Settings showing MACROS Pro, calorie and macro goals, and food suggestions',
			title: 'Set your own goals',
		},
	],
	supportChecklist: [
		'Name the screen or food entry where the problem happened.',
		'Give the email address for our reply.',
		'Say what you expected and what happened instead.',
	],
} as const;
