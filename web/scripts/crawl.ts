import { readFile, readdir } from 'node:fs/promises';
import { join } from 'node:path';

const dist = join(import.meta.dir, '../dist');

const sitemapFiles = (await readdir(dist)).filter(name => /^sitemap(?:-[^/]+)?\.xml$/.test(name));

const urls = [...new Set((await Promise.all(sitemapFiles.map(async name => {
	const xml = await readFile(join(dist, name), 'utf8');

	return [...xml.matchAll(/<loc>(.*?)<\/loc>/g)].map(match => match[1]!.trim());
}))).flat())].sort();

if (urls.length === 0) throw new Error('No sitemap URLs found in web/dist.');

const stripMarkup = (html: string) => html
	.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, ' ')
	.replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi, ' ')
	.replace(/<[^>]+>/g, ' ')
	.replace(/&nbsp;|&#160;/gi, ' ')
	.replace(/&amp;/gi, '&')
	.replace(/&lt;/gi, '<')
	.replace(/&gt;/gi, '>')
	.replace(/&quot;|&#34;/gi, '"')
	.replace(/&#39;|&apos;/gi, "'");

const pagePath = (url: string) => {
	const path = new URL(url).pathname;

	return join(dist, path, path.endsWith('/') ? 'index.html' : '');
};

const pages = await Promise.all(urls.map(async url => {
	const html = await readFile(pagePath(url), 'utf8');
	const main = html.match(/<main\b[^>]*>([\s\S]*?)<\/main>/i)?.[1] ?? '';
	const words = stripMarkup(main).trim().split(/\s+/).filter(Boolean);
	const shingles = new Set(words.slice(0, -4).map((_, index) => words.slice(index, index + 5).join(' ').toLowerCase()));
	const origin = new URL(url).origin;

	const links = [...html.matchAll(/<a\b[^>]*\bhref=["']([^"']+)["'][^>]*>/gi)].flatMap(match => {
		const link = new URL(match[1]!, url);

		return link.origin === origin ? [`${link.origin}${link.pathname}`] : [];
	});

	return { url, words: words.length, shingles, links };
}));

const incoming = new Map(pages.map(page => [page.url, 0]));

for (const page of pages) {
	for (const link of page.links) {
		if (incoming.has(link)) incoming.set(link, incoming.get(link)! + 1);
	}
}

const duplicateFor = (pageIndex: number) => {
	const page = pages[pageIndex]!;
	let nearest: { url: string; similarity: number } | undefined;

	for (const [otherIndex, other] of pages.entries()) {
		if (otherIndex === pageIndex || page.shingles.size === 0 || other.shingles.size === 0) continue;

		let shared = 0;

		for (const shingle of page.shingles) if (other.shingles.has(shingle)) shared += 1;

		const similarity = shared / (page.shingles.size + other.shingles.size - shared);

		if (!nearest || similarity > nearest.similarity) nearest = { url: other.url, similarity };
	}

	return nearest;
};

console.log(`Crawled ${pages.length} sitemap URLs`);

console.log('URL | main words | internal links in | nearest duplicate (5-word shingles)');

for (const [index, page] of pages.entries()) {
	const nearest = duplicateFor(index);

	const duplicate = nearest ? `${nearest.url} (${(nearest.similarity * 100).toFixed(1)}%)` : '—';
	console.log(`${new URL(page.url).pathname} | ${page.words} | ${incoming.get(page.url)} | ${duplicate}`);
}
