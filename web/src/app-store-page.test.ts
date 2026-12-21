import { expect, it } from 'bun:test';
import { readFileSync } from 'node:fs';

const source = (path: string) => readFileSync(new URL(path, import.meta.url), 'utf8');

it('wires the home page download button to the site campaign URL', () => {
	const site = source('./data/site.ts');
	const downloadCta = source('./components/DownloadCta.astro');

	expect(site).toContain("downloadUrl: appStoreCampaignLink('site')");
	expect(downloadCta).toContain('href={site.appStore.downloadUrl}');
});
