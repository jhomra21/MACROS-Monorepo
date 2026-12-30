/// <reference types="bun" />
import { describe, expect, it, spyOn } from 'bun:test';
import worker, { appLinkResponse } from './worker';
import type { WorkerEnv } from './worker';

// Retention failure list: exact-boundary rows must remain, newer rows must remain,
// empty tables must terminate, multi-batch deletion must stop on zero changes, and
// a permanently nonempty batch sequence must stop at the hard iteration cap.

function fakeDatabase() {
	let writes = 0;

	const database = {
		get writes() { return writes; },

		prepare() {
			return {
				bind() {
					return {
						async run() {
							writes += 1;

							return { meta: { changes: 1 } };
						},
					};
				},
			};
		},
		async batch() {
			return [{ meta: { changes: 0 } }, { meta: { changes: 0 } }];
		},
	};

	return database satisfies WorkerEnv['SUPPORT_DB'] & { readonly writes: number };
}

describe('website form hardening', () => {
	it('returns 429 with Retry-After without writing when support quota is exhausted', async () => {
		const db = fakeDatabase();

		const response = await worker.fetch(new Request('https://example.test/api/support', {
			method: 'POST',
			headers: {
				'cf-connecting-ip': '203.0.113.8',
				'content-type': 'application/json',
				accept: 'application/json',
			},
			body: JSON.stringify({ name: 'Test User', email: 'test@example.com', message: 'A detailed message.' }),
		}), {
			ASSETS: { fetch: async () => new Response() },
			SUPPORT_DB: db,
			SUPPORT_LIMITER: { limit: async () => ({ success: false }) },
		});

		expect(response.status).toBe(429);
		expect(response.headers.get('retry-after')).toBe('60');
		expect(db.writes).toBe(0);
	});
});

type FormRow = { created_at: string };

type DatabaseStatement = ReturnType<ReturnType<WorkerEnv['SUPPORT_DB']['prepare']>['bind']>;

function retentionDatabase(rows: { support_requests: FormRow[]; waitlist_entries: FormRow[] }, alwaysDelete = false) {
	let batches = 0;

	const statementMetadata = new WeakMap<DatabaseStatement, {
		table: 'support_requests' | 'waitlist_entries';
		cutoff: string;
	}>();

	const database = {
		get batches() { return batches; },
		rows,

		prepare(query: string) {
			const table = query.includes('support_requests') ? 'support_requests' : 'waitlist_entries';

			return {
				bind(cutoff: string) {
					const statement: DatabaseStatement = {
						async run() {
							return { meta: { changes: 0 } };
						},
					};

					statementMetadata.set(statement, { table, cutoff });

					return statement;
				},
			};
		},

		async batch(statements: DatabaseStatement[]) {
			batches += 1;

			return statements.map((statement) => {
				const metadata = statementMetadata.get(statement);

				if (metadata == null) throw new Error('Missing retention statement metadata.');

				const { table, cutoff } = metadata;

				if (alwaysDelete) return { meta: { changes: 1 } };

				const expired = rows[table].filter((row) => row.created_at < cutoff).slice(0, 500);

				rows[table] = rows[table].filter((row) => !expired.includes(row));

				return { meta: { changes: expired.length } };
			});
		},
	};

	return database satisfies WorkerEnv['SUPPORT_DB'] & { readonly batches: number; rows: typeof rows };
}

async function purgeAt(rows: { support_requests: FormRow[]; waitlist_entries: FormRow[] }, alwaysDelete = false) {
	const database = retentionDatabase(rows, alwaysDelete);

	await worker.scheduled({ scheduledTime: Date.UTC(2026, 9, 25, 3, 17) }, {
		ASSETS: { fetch: async () => new Response() },
		SUPPORT_DB: database,
	});

	return database;
}

describe('website form retention', () => {
	it('preserves rows exactly at the 365-day boundary and newer', async () => {
		const boundary = '2025-10-25 03:17:00';
		const newer = '2025-10-25 03:17:01';

		const rows = {
			support_requests: [
				{ created_at: '2025-10-25 03:16:59' },
				{ created_at: boundary },
				{ created_at: newer },
			],
			waitlist_entries: [
				{ created_at: '2025-10-25 03:16:59' },
				{ created_at: boundary },
				{ created_at: newer },
			],
		};

		await purgeAt(rows);

		expect(rows.support_requests).toEqual([{ created_at: boundary }, { created_at: newer }]);
		expect(rows.waitlist_entries).toEqual([{ created_at: boundary }, { created_at: newer }]);
	});

	it('terminates cleanly for empty tables', async () => {
		const database = await purgeAt({ support_requests: [], waitlist_entries: [] });

		expect(database.batches).toBe(1);
	});

	it('loops over bounded batches until a batch deletes no rows', async () => {
		const old = { created_at: '2020-01-01 00:00:00' };

		const rows = {
			support_requests: Array.from({ length: 501 }, () => ({ ...old })),
			waitlist_entries: [],
		};

		const database = await purgeAt(rows);

		expect(database.batches).toBe(3);
		expect(rows.support_requests).toHaveLength(0);
	});

	it('stops when the hard iteration cap is reached', async () => {
		const database = await purgeAt({ support_requests: [], waitlist_entries: [] }, true);

		expect(database.batches).toBe(100);
	});
});

// Custom-domain failure list: an old workers.dev or www link must not serve duplicate
// content; the redirect must keep the path and query; form POSTs on an old host must not
// be downgraded to GET or write anything; the canonical host and local dev hosts must
// reach assets untouched; a miss must get the 404 page without the missed path's cache
// headers or the visitor's conditional and range headers.
describe('canonical host redirects', () => {
	function hostEnv() {
		const db = fakeDatabase();
		let assetCalls = 0;

		const env = {
			ASSETS: {
				fetch: async () => {
					assetCalls += 1;

					return new Response('asset');
				},
			},
			SUPPORT_DB: db,
		};

		return { env, db, get assetCalls() { return assetCalls; } };
	}

	it('permanently redirects the workers.dev host, keeping path and query', async () => {
		const ctx = hostEnv();
		const response = await worker.fetch(new Request('https://macros-web.jhonra121.workers.dev/guides/how-to-set-macro-goals/?ref=ig'), ctx.env);

		expect(response.status).toBe(301);
		expect(response.headers.get('location')).toBe('https://macrosios.com/guides/how-to-set-macro-goals/?ref=ig');
		expect(ctx.assetCalls).toBe(0);
	});

	it.each(['/contact', '/contact/'])('permanently redirects %s to support', async (path) => {
		const ctx = hostEnv();
		const response = await worker.fetch(new Request(`https://macrosios.com${path}?source=legacy`), ctx.env);

		expect(response.status).toBe(301);
		expect(response.headers.get('location')).toBe('https://macrosios.com/support/?source=legacy');
		expect(ctx.assetCalls).toBe(0);
	});

	it.each(['/order', '/order/'])('sends the short address %s to the order finder with its choices', async (path) => {
		const ctx = hostEnv();
		const response = await worker.fetch(new Request(`https://macrosios.com${path}?chain=dutchBros&type=drinks`), ctx.env);

		expect(response.status).toBe(301);
		expect(response.headers.get('location')).toBe('https://macrosios.com/tools/low-calorie-high-protein-fast-food/?chain=dutchBros&type=drinks');
		expect(ctx.assetCalls).toBe(0);
	});

	const mergedGuides = [
		['/guides/iphone-calorie-tracker-no-account', '/guides/calorie-counter-no-account/'],
		['/guides/iphone-calorie-tracker-offline', '/guides/how-macros-works-offline/'],
		['/guides/free-barcode-and-label-scanning', '/guides/how-label-scanning-works/'],
	] as const;

	const redirectOrigins = ['https://macrosios.com', 'https://www.macrosios.com', 'https://macros-web.jhonra121.workers.dev'];

	const movedRequests = mergedGuides.flatMap(([from, to]) => redirectOrigins.flatMap((origin) =>
		[from, `${from}/`].flatMap((path) => ['GET', 'HEAD'].map((method) => ({ method, url: `${origin}${path}`, to })))));

	it.each(movedRequests)('permanently redirects $method $url to the merged guide in one hop', async ({ method, url, to }) => {
		const ctx = hostEnv();
		const response = await worker.fetch(new Request(`${url}?ref=ig`, { method }), ctx.env);

		expect(response.status).toBe(301);
		expect(response.headers.get('location')).toBe(`https://macrosios.com${to}?ref=ig`);
		expect(ctx.assetCalls).toBe(0);
	});

	it('permanently redirects www to the apex host', async () => {
		const ctx = hostEnv();
		const response = await worker.fetch(new Request('https://www.macrosios.com/'), ctx.env);

		expect(response.status).toBe(301);
		expect(response.headers.get('location')).toBe('https://macrosios.com/');
	});

	it('uses 308 for form posts on an old host and writes nothing', async () => {
		const ctx = hostEnv();

		const response = await worker.fetch(new Request('https://macros-web.jhonra121.workers.dev/api/waitlist', {
			method: 'POST',
			headers: { 'content-type': 'application/json', accept: 'application/json' },
			body: JSON.stringify({ email: 'test@example.com' }),
		}), ctx.env);

		expect(response.status).toBe(308);
		expect(response.headers.get('location')).toBe('https://macrosios.com/api/waitlist');
		expect(ctx.db.writes).toBe(0);
	});

	it('answers a missing file with the 404 page fetched by its own path', async () => {
		const requested: Request[] = [];

		const env = {
			ASSETS: {
				fetch: async (input: RequestInfo | URL) => {
					const request = new Request(input);

					requested.push(request);

					return new URL(request.url).pathname === '/404/'
						? new Response('not found page', { headers: { 'Cache-Control': 'public, max-age=0, must-revalidate' } })
						: new Response(null, { status: 404, headers: { 'Cache-Control': 'public, max-age=31536000, immutable' } });
				},
			},
			SUPPORT_DB: fakeDatabase(),
		};

		const response = await worker.fetch(new Request('https://macrosios.com/_astro/missing.abc123.js', {
			headers: { 'If-None-Match': '"stale"', Range: 'bytes=0-10' },
		}), env);

		expect(response.status).toBe(404);
		expect(await response.text()).toBe('not found page');
		expect(response.headers.get('cache-control')).toBe('public, max-age=0, must-revalidate');
		expect(requested.map((request) => new URL(request.url).pathname)).toEqual(['/_astro/missing.abc123.js', '/404/']);
		expect(requested[1]?.headers.has('if-none-match')).toBe(false);
		expect(requested[1]?.headers.has('range')).toBe(false);
	});

	it('answers a missing video with the plain 404 page, not a byte range', async () => {
		const env = {
			ASSETS: {
				fetch: async (input: RequestInfo | URL) => new URL(new Request(input).url).pathname === '/404/'
					? new Response('not found page')
					: new Response(null, { status: 404, headers: { 'Cache-Control': 'public, max-age=31536000, immutable' } }),
			},
			SUPPORT_DB: fakeDatabase(),
		};

		const response = await worker.fetch(new Request('https://macrosios.com/media/missing.abc123.mp4', {
			headers: { Range: 'bytes=0-1' },
		}), env);

		expect(response.status).toBe(404);
		expect(await response.text()).toBe('not found page');
		expect(response.headers.has('content-range')).toBe(false);
		expect(response.headers.get('cache-control')).toBeNull();
	});

	it('serves the canonical host and local dev hosts from assets', async () => {
		for (const url of ['https://macrosios.com/guides/', 'http://localhost:8787/', 'https://example.test/about/']) {
			const ctx = hostEnv();
			const response = await worker.fetch(new Request(url), ctx.env);

			expect(response.status).toBe(200);
			expect(ctx.assetCalls).toBe(1);
		}
	});
});

describe('security.txt endpoint', () => {
	it('publishes the contact, fixed RFC 9116 expiry, languages, and canonical URL as plain text', async () => {
		const { createSecurityTxt } = await import('./lib/security-txt');
		const response = createSecurityTxt('support@macrosios.com', 'https://macrosios.com/.well-known/security.txt');
		const body = await response.text();

		expect(response.headers.get('content-type')).toBe('text/plain; charset=utf-8');
		expect(body).toContain('Contact: mailto:support@macrosios.com\n');
		expect(body).toContain('Expires: 2027-12-16T00:00:00.000Z\n');
		expect(body).toContain('Preferred-Languages: en\n');
		expect(body).toContain('Canonical: https://macrosios.com/.well-known/security.txt\n');
	});
});

describe('app smart link', () => {
	function appRequest(path: string, userAgent: string) {
		return worker.fetch(new Request(`https://macrosios.com${path}`, {
			headers: { 'user-agent': userAgent },
		}), {
			ASSETS: { fetch: async () => new Response('asset') },
			SUPPORT_DB: fakeDatabase(),
		});
	}

	it('redirects iPhone Safari directly to the App Store', async () => {
		const response = await appRequest('/app', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1');

		expect(response.status).toBe(302);
		expect(response.headers.get('location')).toBe('https://apps.apple.com/app/id6767565938');
	});

	it('uses the configured provider token for valid sources', async () => {
		const response = await appRequest('/app?src=tiktok', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1');

		expect(response.status).toBe(302);
		expect(response.headers.get('location')).toBe('https://apps.apple.com/app/apple-store/id6767565938?pt=128881288&ct=tiktok&mt=8');
	});

	it('redirects /tt/ to the TikTok campaign on iPhone Safari', async () => {
		const response = await appRequest('/tt/', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1');

		expect(response.status).toBe(302);
		expect(response.headers.get('location')).toBe('https://apps.apple.com/app/apple-store/id6767565938?pt=128881288&ct=tiktok&mt=8');
	});

	it('leaves the App Store URL unchanged when an empty provider token is injected', () => {
		const response = appLinkResponse(
			'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Version/18.0 Mobile/15E148 Safari/604.1',
			'tiktok',
			'',
		);

		expect(response.headers.get('location')).toBe('https://apps.apple.com/app/id6767565938');
	});

	it('adds Apple campaign parameters when the provider token is injected', async () => {
		const response = appLinkResponse(
			'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Version/18.0 Mobile/15E148 Safari/604.1',
			'tiktok',
			'provider-token',
		);

		const location = new URL(response.headers.get('location') ?? '');

		expect(response.status).toBe(302);
		expect(location.origin + location.pathname).toBe('https://apps.apple.com/app/apple-store/id6767565938');
		expect(location.searchParams.get('pt')).toBe('provider-token');
		expect(location.searchParams.get('ct')).toBe('tiktok');
		expect(location.searchParams.get('mt')).toBe('8');
	});

	it('ignores unknown campaign sources', async () => {
		const response = await appRequest('/app?src=unknown', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1');

		expect(response.status).toBe(302);
		expect(response.headers.get('location')).toBe('https://apps.apple.com/app/id6767565938');
	});

	it('shows Open in browser instructions in TikTok in-app browser', async () => {
		const response = await appRequest('/app/?src=tiktok', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 TikTok 38.0.0');
		const page = await response.text();

		expect(response.status).toBe(200);
		expect(page).toContain('Open in Safari to download MACROS');
		expect(page).toContain('Tap •••, then Open in browser');
		expect(page).toContain('Download on the App Store');
		expect(page).toContain('href="https://apps.apple.com/app/apple-store/id6767565938?pt=128881288&amp;ct=tiktok&amp;mt=8"');
		expect(response.headers.get('x-robots-tag')).toBe('noindex, nofollow');
	});

	it('keeps the order finder campaign in the TikTok in-app browser', async () => {
		const response = await appRequest('/app?src=orderfinder', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 TikTok 38.0.0');
		const page = await response.text();

		expect(response.status).toBe(200);
		expect(page).toContain('Tap •••, then Open in browser');
		expect(page).toContain('ct=orderfinder&amp;mt=8');
	});

	it('shows the TikTok browser instructions at /tt without dropping the campaign', async () => {
		const response = await appRequest('/tt', 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 TikTok 38.0.0');
		const page = await response.text();

		expect(response.status).toBe(200);
		expect(page).toContain('Open in Safari to download MACROS');
		expect(page).toContain('href="https://apps.apple.com/app/apple-store/id6767565938?pt=128881288&amp;ct=tiktok&amp;mt=8"');
		expect(response.headers.get('x-robots-tag')).toBe('noindex, nofollow');
	});

	it('shows the general download page on desktop', async () => {
		const response = await appRequest('/app', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/130.0.0.0 Safari/537.36');
		const page = await response.text();

		expect(response.status).toBe(200);
		expect(page).toContain('MACROS is an iPhone food diary.');
		expect(page).not.toContain('Open in browser');
		expect(page).toContain('Download on the App Store');
	});
});

// TikTok visit failure list (the bio shows plain macrosios.com, so pages, not URLs, carry the source):
// - A page opened inside TikTok keeps a ct=site button, so its downloads count as ordinary site downloads.
// - The button skips /app, so the visitor never sees how to leave TikTok's browser.
// - Other visitors get the TikTok link, or other App Store links and the order finder's own source change.
// - Non-HTML files, status codes, or headers change.
describe('visits from the TikTok in-app browser', () => {
	const tiktokAgent = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 musical_ly_38.0.0 BytedanceWebview';
	const safariAgent = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';

	const html = '<a href="https://apps.apple.com/app/apple-store/id6767565938?pt=128881288&amp;ct=site&amp;mt=8">Download</a>'
		+ '<a href="/app?src=orderfinder">Order finder</a><a href="https://apps.apple.com/app/id6767565938">Listing</a>';

	function pageRequest(userAgent: string, contentType = 'text/html; charset=utf-8', status = 200) {
		return worker.fetch(new Request('https://macrosios.com/', { headers: { 'user-agent': userAgent } }), {
			ASSETS: { fetch: async () => new Response(html, { status, headers: { 'content-type': contentType, 'x-kept': 'yes' } }) },
			SUPPORT_DB: fakeDatabase(),
		});
	}

	it('sends site download buttons through the TikTok link', async () => {
		const response = await pageRequest(tiktokAgent);
		const page = await response.text();

		expect(response.status).toBe(200);
		expect(response.headers.get('x-kept')).toBe('yes');
		expect(page).toContain('<a href="/app?src=tiktok">Download</a>');
		expect(page).not.toContain('ct=site');
		expect(page).toContain('<a href="/app?src=orderfinder">Order finder</a>');
		expect(page).toContain('<a href="https://apps.apple.com/app/id6767565938">Listing</a>');
	});

	it('leaves pages unchanged for other browsers', async () => {
		expect(await (await pageRequest(safariAgent)).text()).toBe(html);
	});

	it('leaves files that are not HTML unchanged', async () => {
		expect(await (await pageRequest(tiktokAgent, 'text/plain; charset=utf-8')).text()).toBe(html);
	});
});

// Byte-range failure list for /media/ (Safari plays MP4 only after a 206 to its bytes=0-1 probe):
// - Window: first-bytes, middle, open-ended, suffix, clamped, and single-byte ranges return exactly
//   those bytes with Content-Range, whatever the upstream chunk size (one byte, mid-window, larger than the file).
// - Streaming: the file is never buffered; the upstream is read only up to the range end and then
//   cancelled, and cancelling the response cancels the upstream.
// - 416 with bytes */size for a start at or past the end, bytes=-0, and any range on an empty file.
// - Whole file as 200 for multi-range, malformed, or end-before-start Range headers.
// - The static-assets binding sends no Content-Length (checked in wrangler dev), so a missing, non-numeric,
//   or negative one makes the file be measured by reading it, up to 8 MiB; a bigger file is sent whole as 200.
// - If-Range (RFC 9110 §13.1.5): a strong ETag must match a strong asset ETag; weak tags on either side,
//   a missing asset ETag, or an unknown validator mean 200. A date matches only when it equals
//   Last-Modified exactly and that Last-Modified is at least a second older than now (tested at
//   -5 s, 0, 999, and 1000 ms with a stubbed clock); a missing, mismatched, or malformed date means 200.
// - HEAD is never sliced; 304 and 404 pass through; Content-Type, Cache-Control, and ETag survive;
//   non-media paths keep the plain asset response.

const mediaBytes = Uint8Array.from({ length: 1000 }, (_, index) => index % 251);

type UpstreamProbe = { pulled: number; cancelled: boolean };

type MediaOptions = {
	status?: number;
	headers?: Record<string, string>;
	omitLength?: boolean;
	chunkSize?: number;
	bytes?: Uint8Array<ArrayBuffer>;
	probe?: UpstreamProbe;
};

function chunkedBody(bytes: Uint8Array, chunkSize: number, probe: UpstreamProbe) {
	let offset = 0;

	return new ReadableStream<Uint8Array>({
		pull(controller) {
			if (offset >= bytes.length) return controller.close();

			controller.enqueue(bytes.slice(offset, offset + chunkSize));
			offset += chunkSize;
			probe.pulled += 1;
		},
		cancel() {
			probe.cancelled = true;
		},
	});
}

function mediaEnv({ status = 200, headers: extra = {}, omitLength = false, chunkSize, bytes = mediaBytes, probe }: MediaOptions = {}) {
	return {
		ASSETS: {
			async fetch(input: RequestInfo | URL, init?: RequestInit) {
				const request = new Request(input, init);

				const headers = new Headers({
					'Content-Type': 'video/mp4',
					'Cache-Control': 'public, max-age=31536000, immutable',
					ETag: '"abc"',
					'Content-Length': String(bytes.length),
					...extra,
				});

				if (omitLength) headers.delete('Content-Length');

				if (status !== 200) return new Response(null, { status, headers });

				if (request.method === 'HEAD') return new Response(null, { headers });

				return new Response(chunkSize == null ? bytes : chunkedBody(bytes, chunkSize, probe ?? { pulled: 0, cancelled: false }), { headers });
			},
		},
		SUPPORT_DB: fakeDatabase(),
	};
}

function mediaRequest(headers: Record<string, string> = {}, path = '/media/demo.mp4', method = 'GET') {
	return new Request(`http://localhost${path}`, { method, headers });
}

async function bodyBytes(response: Response) {
	return new Uint8Array(await response.arrayBuffer());
}

describe('media byte ranges', () => {
	it('answers the first-bytes probe with exactly those bytes', async () => {
		const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-1' }), mediaEnv());

		expect(response.status).toBe(206);
		expect(response.headers.get('content-range')).toBe('bytes 0-1/1000');
		expect(response.headers.get('content-length')).toBe('2');
		expect(response.headers.get('accept-ranges')).toBe('bytes');
		expect(response.headers.get('content-type')).toBe('video/mp4');
		expect(response.headers.get('cache-control')).toBe('public, max-age=31536000, immutable');
		expect(response.headers.get('etag')).toBe('"abc"');
		expect([...(await bodyBytes(response))]).toEqual([0, 1]);
	});

	it('serves open-ended, clamped, and suffix ranges', async () => {
		const cases = [
			['bytes=990-', 'bytes 990-999/1000', 990, 1000],
			['bytes=995-5000', 'bytes 995-999/1000', 995, 1000],
			['bytes=-10', 'bytes 990-999/1000', 990, 1000],
			['bytes=-5000', 'bytes 0-999/1000', 0, 1000],
		] as const;

		for (const [range, contentRange, start, end] of cases) {
			const response = await worker.fetch(mediaRequest({ Range: range }), mediaEnv());

			expect(response.status).toBe(206);
			expect(response.headers.get('content-range')).toBe(contentRange);
			expect(await bodyBytes(response)).toEqual(mediaBytes.slice(start, end));
		}
	});

	it('slices the same window from any upstream chunking', async () => {
		const windows = [[0, 0], [0, 9], [5, 20], [395, 405], [499, 500], [990, 999], [999, 999], [0, 999]] as const;

		for (const chunkSize of [1, 7, 64, 400, 1000, 5000]) {
			for (const [start, end] of windows) {
				const response = await worker.fetch(mediaRequest({ Range: `bytes=${start}-${end}` }), mediaEnv({ chunkSize }));

				expect(response.status).toBe(206);
				expect(response.headers.get('content-length')).toBe(String(end - start + 1));
				expect(await bodyBytes(response)).toEqual(mediaBytes.slice(start, end + 1));
			}

			const tail = await worker.fetch(mediaRequest({ Range: 'bytes=-10' }), mediaEnv({ chunkSize }));

			expect(await bodyBytes(tail)).toEqual(mediaBytes.slice(990));
		}
	});

	it('stops reading and cancels the upstream after the range end', async () => {
		const probe = { pulled: 0, cancelled: false };
		const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-9' }), mediaEnv({ chunkSize: 100, probe }));

		expect(await bodyBytes(response)).toEqual(mediaBytes.slice(0, 10));
		expect(probe.cancelled).toBe(true);
		expect(probe.pulled).toBeLessThanOrEqual(2);
	});

	it('cancels the upstream when the client cancels, without buffering ahead', async () => {
		const probe = { pulled: 0, cancelled: false };
		const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-899' }), mediaEnv({ chunkSize: 100, probe }));
		const reader = response.body!.getReader();

		expect((await reader.read()).value?.byteLength).toBe(100);
		expect(probe.pulled).toBeLessThanOrEqual(4);

		await reader.cancel();

		expect(probe.cancelled).toBe(true);
		expect(probe.pulled).toBeLessThan(9);
	});

	it('rejects unsatisfiable ranges with 416', async () => {
		for (const range of ['bytes=1000-', 'bytes=2000-3000', 'bytes=-0']) {
			const response = await worker.fetch(mediaRequest({ Range: range }), mediaEnv());

			expect(response.status).toBe(416);
			expect(response.headers.get('content-range')).toBe('bytes */1000');
		}

		const empty = await worker.fetch(mediaRequest({ Range: 'bytes=0-' }), mediaEnv({ bytes: new Uint8Array(0) }));

		expect(empty.status).toBe(416);
		expect(empty.headers.get('content-range')).toBe('bytes */0');
	});

	it('returns the whole file for multi-range, malformed, or absent Range headers', async () => {
		const wholeFileHeaders: Record<string, string>[] = [{ Range: 'bytes=0-1,5-6' }, { Range: 'items=0-1' }, { Range: 'bytes=5-2' }, {}];

		for (const headers of wholeFileHeaders) {
			const response = await worker.fetch(mediaRequest(headers), mediaEnv());

			expect(response.status).toBe(200);
			expect(response.headers.get('accept-ranges')).toBe('bytes');
			expect((await response.arrayBuffer()).byteLength).toBe(1000);
		}
	});

	it('measures the file itself when the asset sends no usable Content-Length', async () => {
		const unusable = [{ omitLength: true }, { headers: { 'Content-Length': 'abc' } }, { headers: { 'Content-Length': '-5' } }];

		for (const options of unusable) {
			for (const [range, status, contentRange, expected] of [
				['bytes=995-', 206, 'bytes 995-999/1000', mediaBytes.slice(995)],
				['bytes=-10', 206, 'bytes 990-999/1000', mediaBytes.slice(990)],
				['bytes=1000-', 416, 'bytes */1000', new Uint8Array(0)],
			] as const) {
				const response = await worker.fetch(mediaRequest({ Range: range }), mediaEnv({ ...options, chunkSize: 100 }));

				expect(response.status).toBe(status);
				expect(response.headers.get('content-range')).toBe(contentRange);
				expect(await bodyBytes(response)).toEqual(expected);
			}
		}

		const empty = await worker.fetch(mediaRequest({ Range: 'bytes=0-' }), mediaEnv({ omitLength: true, bytes: new Uint8Array(0) }));

		expect(empty.status).toBe(416);
		expect(empty.headers.get('content-range')).toBe('bytes */0');
	});

	it('sends the whole file when it is too large to measure without a Content-Length', async () => {
		const large = new Uint8Array(8 * 1024 * 1024 + 1);
		const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-1' }), mediaEnv({ omitLength: true, bytes: large, chunkSize: 1024 * 1024 }));

		expect(response.status).toBe(200);
		expect(response.headers.get('content-range')).toBeNull();
		expect((await response.arrayBuffer()).byteLength).toBe(large.length);
	});

	it('honours If-Range only for a matching strong ETag', async () => {
		const cases: [string, Record<string, string>, number][] = [
			['"abc"', {}, 206],
			['"old"', {}, 200],
			['W/"abc"', {}, 200],
			['"abc"', { ETag: 'W/"abc"' }, 200],
			['W/"abc"', { ETag: 'W/"abc"' }, 200],
			['"abc"', { ETag: '' }, 200],
		];

		for (const [ifRange, assetHeaders, status] of cases) {
			const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-1', 'If-Range': ifRange }), mediaEnv({ headers: assetHeaders }));

			expect(response.status).toBe(status);
			expect((await response.arrayBuffer()).byteLength).toBe(status === 206 ? 2 : 1000);
		}
	});

	it('honours an If-Range date only when it equals a strong Last-Modified', async () => {
		const old = 'Wed, 21 Oct 2015 07:28:00 GMT';

		const cases: [string, Record<string, string>, number][] = [
			[old, { 'Last-Modified': old }, 206],
			[old, { 'Last-Modified': 'Thu, 22 Oct 2015 07:28:00 GMT' }, 200],
			[old, {}, 200],
			['not a date', { 'Last-Modified': old }, 200],
			['not a date', { 'Last-Modified': 'not a date' }, 200],
			['', { 'Last-Modified': old }, 200],
		];

		for (const [ifRange, assetHeaders, status] of cases) {
			const response = await worker.fetch(
				mediaRequest({ Range: 'bytes=0-1', 'If-Range': ifRange }),
				mediaEnv({ headers: { ETag: '', ...assetHeaders } }),
			);

			expect(response.status).toBe(status);
		}
	});

	it('treats Last-Modified as strong only from one second before now', async () => {
		const modified = 'Wed, 21 Oct 2015 07:28:00 GMT';
		const clock = spyOn(Date, 'now');

		try {
			for (const [elapsed, status] of [[-5000, 200], [0, 200], [999, 200], [1000, 206]] as const) {
				clock.mockReturnValue(Date.parse(modified) + elapsed);

				const response = await worker.fetch(
					mediaRequest({ Range: 'bytes=0-1', 'If-Range': modified }),
					mediaEnv({ headers: { ETag: '', 'Last-Modified': modified } }),
				);

				expect(response.status).toBe(status);
			}
		} finally {
			clock.mockRestore();
		}
	});

	it('never slices HEAD and passes 304 and 404 through', async () => {
		const head = await worker.fetch(mediaRequest({ Range: 'bytes=0-1' }, '/media/demo.mp4', 'HEAD'), mediaEnv());

		expect(head.status).toBe(200);
		expect(head.headers.get('accept-ranges')).toBe('bytes');

		for (const status of [304, 404]) {
			const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-1' }), mediaEnv({ status }));

			expect(response.status).toBe(status);
			expect(response.headers.get('content-range')).toBeNull();
		}
	});

	it('leaves non-media assets alone', async () => {
		const response = await worker.fetch(mediaRequest({ Range: 'bytes=0-1' }, '/favicon.ico'), mediaEnv());

		expect(response.status).toBe(200);
		expect(response.headers.get('accept-ranges')).toBeNull();
		expect((await response.arrayBuffer()).byteLength).toBe(1000);
	});
});
