import { z } from 'zod';
import {
	getSupportRedirectPath,
	supportStatusMessages,
	validateSupportRequest,
} from './lib/support';
import { redirectHosts, siteOrigin } from './data/origin';
import {
	appStoreCampaignLink,
	appStoreProviderToken,
	isAppStoreCampaignSource,
} from './data/app-store';
import { withByteRange } from './lib/byte-range';
import { isJsonRequest, jsonResponse, parseRequest } from './lib/request';
import {
	validateWaitlistRequest,
	waitlistStatusMessages,
	type WaitlistRequestInput,
} from './lib/waitlist';

type AssetsBinding = {
	fetch(input: RequestInfo | URL, init?: RequestInit): Promise<Response>;
};

type SupportDatabase = {
	prepare(query: string): {
		bind(...values: (string | number)[]): PreparedStatement;
	};
	batch(statements: PreparedStatement[]): Promise<Array<{ meta: { changes?: number } }>>;
};

type PreparedStatement = {
	run(): Promise<{ meta: { changes?: number } }>;
};

const FORM_RETENTION_DAYS = 365;

const FORM_RETENTION_BATCH_SIZE = 500;

const FORM_RETENTION_MAX_ITERATIONS = 100;

const FORM_TABLES = ['support_requests', 'waitlist_entries'] as const;

function retentionCutoff(scheduledTime: number): string {
	const cutoff = new Date(scheduledTime);
	cutoff.setUTCDate(cutoff.getUTCDate() - FORM_RETENTION_DAYS);

	return cutoff.toISOString().slice(0, 19).replace('T', ' ');
}

async function purgeExpiredForms(database: SupportDatabase, scheduledTime: number): Promise<void> {
	const cutoff = retentionCutoff(scheduledTime);
	const counts = { support_requests: 0, waitlist_entries: 0 };
	let iterations = 0;
	let lastDeleted = 0;

	while (iterations < FORM_RETENTION_MAX_ITERATIONS) {
		const statements = FORM_TABLES.map((table) =>
			database.prepare(
				`DELETE FROM ${table} WHERE rowid IN (SELECT rowid FROM ${table} WHERE created_at < ? LIMIT ${FORM_RETENTION_BATCH_SIZE})`,
			).bind(cutoff),
		);

		const results = await database.batch(statements);
		iterations += 1;
		lastDeleted = 0;

		for (const [index, table] of FORM_TABLES.entries()) {
			const deleted = Number(results[index]?.meta.changes ?? 0);
			counts[table] += deleted;
			lastDeleted += deleted;
		}

		if (lastDeleted === 0) break;
	}

	console.log(JSON.stringify({
		event: 'form-retention-purge',
		supportRequests: counts.support_requests,
		waitlistEntries: counts.waitlist_entries,
		iterations,
		capped: iterations === FORM_RETENTION_MAX_ITERATIONS && lastDeleted > 0,
	}));
}

export type WorkerEnv = {
	ASSETS: AssetsBinding;
	SUPPORT_DB: SupportDatabase;
	SUPPORT_LIMITER?: { limit(options: { key: string }): Promise<{ success: boolean }> };
	WAITLIST_LIMITER?: { limit(options: { key: string }): Promise<{ success: boolean }> };
};

type WaitlistInsertResult = 'inserted' | 'existing';

function textResponse(status: number, message: string): Response {
	return new Response(message, {
		status,
		headers: {
			'content-type': 'text/plain; charset=utf-8',
			'X-Robots-Tag': 'noindex',
		},
	});
}

function redirectResponse(request: Request, path: string): Response {
	return Response.redirect(new URL(path, request.url), 303);
}

async function insertSupportRequest(
	input: {
		name: string;
		email: string;
		message: string;
	},
	env: WorkerEnv,
): Promise<void> {
	await env.SUPPORT_DB.prepare(
		`INSERT INTO support_requests (name, email, message) VALUES (?, ?, ?)`,
	)
		.bind(input.name, input.email, input.message)
		.run();
}

async function insertWaitlistEntry(
	input: WaitlistRequestInput,
	env: WorkerEnv,
): Promise<WaitlistInsertResult> {
	const result = await env.SUPPORT_DB.prepare(
		`INSERT OR IGNORE INTO waitlist_entries (email) VALUES (?)`,
	)
		.bind(input.email)
		.run();

	return Number(result.meta.changes ?? 0) > 0 ? 'inserted' : 'existing';
}

async function handleSupportRequest(request: Request, env: WorkerEnv): Promise<Response> {
	const body = await parseRequest(request);

	if (hasHoneypotValue(body)) {
		return isJsonRequest(request)
			? jsonResponse(200, { message: supportStatusMessages.submitted })
			: redirectResponse(request, getSupportRedirectPath('submitted'));
	}

	const parsed = validateSupportRequest(body);

	if (!parsed.success) {
		if (isJsonRequest(request)) {
			return jsonResponse(400, {
				message: parsed.message,
				fieldErrors: parsed.fieldErrors,
			});
		}

		return redirectResponse(request, getSupportRedirectPath('invalid'));
	}

	try {
		await insertSupportRequest(parsed.data, env);
	} catch {
		if (isJsonRequest(request)) {
			return jsonResponse(500, {
				message: supportStatusMessages.error,
			});
		}

		return redirectResponse(request, getSupportRedirectPath('error'));
	}

	if (isJsonRequest(request)) {
		return jsonResponse(200, {
			message: supportStatusMessages.submitted,
		});
	}

	return redirectResponse(request, getSupportRedirectPath('submitted'));
}

async function handleWaitlistRequest(request: Request, env: WorkerEnv): Promise<Response> {
	const body = await parseRequest(request);

	if (hasHoneypotValue(body)) {
		return isJsonRequest(request)
			? jsonResponse(200, { message: waitlistStatusMessages.submitted })
			: textResponse(200, waitlistStatusMessages.submitted);
	}

	const parsed = validateWaitlistRequest(body);

	if (!parsed.success) {
		if (isJsonRequest(request)) {
			return jsonResponse(400, {
				message: parsed.message,
				fieldErrors: parsed.fieldErrors,
			});
		}

		return textResponse(400, parsed.message);
	}

	try {
		const insertResult = await insertWaitlistEntry(parsed.data, env);

		const message =
			insertResult === 'inserted'
				? waitlistStatusMessages.submitted
				: waitlistStatusMessages.alreadyJoined;

		if (isJsonRequest(request)) {
			return jsonResponse(200, { message });
		}

		return textResponse(200, message);
	} catch {
		if (isJsonRequest(request)) {
			return jsonResponse(500, {
				message: waitlistStatusMessages.error,
			});
		}

		return textResponse(500, waitlistStatusMessages.error);
	}
}

// Keys have no trailing slash. Each also needs its slashless form in wrangler.jsonc `run_worker_first`.
const movedPaths = new Map([
	['/contact', '/support/'],
	['/order', '/tools/low-calorie-high-protein-fast-food/'],
	['/guides/iphone-calorie-tracker-no-account', '/guides/calorie-counter-no-account/'],
	['/guides/iphone-calorie-tracker-offline', '/guides/how-macros-works-offline/'],
	['/guides/free-barcode-and-label-scanning', '/guides/how-label-scanning-works/'],
]);

function canonicalRedirect(request: Request): Response | null {
	const url = new URL(request.url);
	const isRead = request.method === 'GET' || request.method === 'HEAD';
	const movedTo = movedPaths.get(url.pathname.replace(/\/$/, ''));

	if (movedTo != null && isRead) {
		return new Response(null, {
			status: 301,
			headers: { Location: new URL(movedTo + url.search, siteOrigin).href },
		});
	}

	if (!redirectHosts.has(url.hostname)) return null;

	// 308 keeps a form POST a POST; 301 is the conventional signal for page moves.
	const status = isRead ? 301 : 308;

	return new Response(null, {
		status,
		headers: { Location: new URL(url.pathname + url.search, siteOrigin).href },
	});
}

function isTikTokBrowser(userAgent: string): boolean {
	return /tiktok|musical_ly|bytedancewebview/i.test(userAgent);
}

// The TikTok bio shows plain macrosios.com, so the visitor's browser, not the URL, identifies the visit.
// /app then explains how to leave TikTok's browser and keeps the TikTok source.
function withTikTokDownloads(request: Request, response: Response): Response {
	if (!isTikTokBrowser(request.headers.get('user-agent') ?? '')
		|| !(response.headers.get('content-type') ?? '').startsWith('text/html')) return response;

	return new HTMLRewriter()
		.on('a[href*="ct=site"]', {
			element(link) {
				link.setAttribute('href', '/app?src=tiktok');
			},
		})
		.transform(response);
}

export function appLinkResponse(
	userAgent: string,
	campaignSource: string | null = null,
	providerToken = appStoreProviderToken,
): Response {
	const storeLink = appStoreCampaignLink(campaignSource, providerToken);
	const lowerCaseAgent = userAgent.toLowerCase();
	const inAppBrowser = /tiktok|musical_ly|bytedancewebview|instagram|fban|fbav/.test(lowerCaseAgent);
	const isTikTok = isTikTokBrowser(userAgent);

	const isIOSBrowser = /iphone|ipad|ipod/.test(lowerCaseAgent)
		&& lowerCaseAgent.includes('safari')
		&& !/crios|fxios|edgios|opios/.test(lowerCaseAgent)
		&& !inAppBrowser;

	const source = isTikTok
		? 'tiktok'
		: lowerCaseAgent.includes('instagram')
			? 'instagram'
			: isIOSBrowser
				? 'ios'
				: 'other';

	console.log(`app_link source=${source}`);

	if (source === 'ios') {
		return new Response(null, {
			status: 302,
			headers: { Location: storeLink, 'Cache-Control': 'no-store' },
		});
	}

	const instructions = inAppBrowser
		? '<p class="instructions">Open in Safari to download MACROS<br><strong>Tap •••, then Open in browser</strong></p>'
		: '<p>MACROS is an iPhone food diary. <a href="/">Learn about MACROS</a>.</p>';

	const page = `<!doctype html>
<html lang="en">
<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<meta name="robots" content="noindex, nofollow">
	<title>Download MACROS</title>
	<style>
		:root { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; color: #1d1d1f; background: #f5f5f7; }
		* { box-sizing: border-box; }
		body { min-height: 100svh; margin: 0; display: grid; place-items: center; padding: 24px; }
		main { width: min(100%, 380px); padding: 36px 24px; text-align: center; background: #fff; border: 1px solid #e5e5e7; border-radius: 28px; box-shadow: 0 12px 40px #1d1d1f12; }
		img.icon { width: 76px; height: 76px; border-radius: 17px; }
		h1 { margin: 18px 0 8px; font-size: 30px; letter-spacing: -1px; }
		p { margin: 0 0 22px; color: #66666b; line-height: 1.5; }
		.instructions { margin: 24px 0; padding: 16px; border-radius: 14px; background: #f2f2f7; color: #1d1d1f; font-size: 18px; }
		a { color: inherit; }
		a.badge { display: inline-block; margin: 0 0 20px; }
		a.badge img { display: block; width: 180px; height: 60px; }
	</style>
</head>
<body>
	<main>
		<img class="icon" src="/apple-touch-icon.png" width="76" height="76" alt="">
		<h1>MACROS</h1>
		${instructions}
		<a class="badge" href="${storeLink.replaceAll('&', '&amp;')}"><img src="/download-on-the-app-store.svg" width="180" height="60" alt="Download on the App Store"></a>
	</main>
</body>
</html>`;

	return new Response(page, {
		headers: {
			'Cache-Control': 'no-store',
			'Content-Type': 'text/html; charset=utf-8',
			'X-Robots-Tag': 'noindex, nofollow',
		},
	});
}

// not_found_handling is "none", so every miss reaches the Worker. The 404 page is fetched by its own
// path: _headers rules match the request path, so a miss under /_astro/* would otherwise get immutable.
async function serveAsset(request: Request, env: WorkerEnv): Promise<Response> {
	const response = await env.ASSETS.fetch(request);

	if (response.status !== 404) return response;

	const page = await env.ASSETS.fetch(new URL('/404/', request.url));

	return new Response(page.body, { status: 404, headers: page.headers });
}

export default {
	async fetch(request: Request, env: WorkerEnv): Promise<Response> {
		const redirect = canonicalRedirect(request);

		if (redirect != null) return redirect;

		const url = new URL(request.url);

		if ((url.pathname === '/app' || url.pathname === '/app/' || url.pathname === '/tt' || url.pathname === '/tt/')
			&& (request.method === 'GET' || request.method === 'HEAD')) {
			const source = url.pathname === '/tt' || url.pathname === '/tt/'
				? 'tiktok'
				: url.searchParams.get('src');

			const allowedSource = source != null && isAppStoreCampaignSource(source)
				? source
				: null;

			return appLinkResponse(request.headers.get('user-agent') ?? '', allowedSource);
		}

		if (request.method === 'POST' && url.pathname === '/api/support') {
			const limited = await enforceFormLimit(request, env.SUPPORT_LIMITER);

			if (limited != null) {
				return limited;
			}

			return handleSupportRequest(request, env);
		}

		if (request.method === 'POST' && url.pathname === '/api/waitlist') {
			const limited = await enforceFormLimit(request, env.WAITLIST_LIMITER);

			if (limited != null) {
				return limited;
			}

			return handleWaitlistRequest(request, env);
		}

		const asset = withTikTokDownloads(request, await serveAsset(request, env));

		return url.pathname.startsWith('/media/') ? withByteRange(request, asset) : asset;
	},
	async scheduled(controller: Pick<ScheduledController, 'scheduledTime'>, env: WorkerEnv): Promise<void> {
		await purgeExpiredForms(env.SUPPORT_DB, controller.scheduledTime);
	},
};

function hasHoneypotValue(body: Awaited<ReturnType<typeof parseRequest>>): boolean {
	const parsed = honeypotSchema.safeParse(body);

	return parsed.success && (parsed.data.website?.trim().length ?? 0) > 0;
}

const honeypotSchema = z.object({ website: z.string().optional() }).loose();

async function enforceFormLimit(
	request: Request,
	limiter: WorkerEnv['SUPPORT_LIMITER'],
): Promise<Response | null> {
	if (limiter == null) return null;

	const ip = request.headers.get('cf-connecting-ip')?.trim() || 'unknown-client';
	const { success } = await limiter.limit({ key: ip });

	return success ? null : new Response(JSON.stringify({ message: 'Too many requests. Please try again in a minute.' }), {
		status: 429,
		headers: {
			'Cache-Control': 'no-store',
			'Content-Type': 'application/json; charset=utf-8',
			'Retry-After': '60',
		},
	});
}
