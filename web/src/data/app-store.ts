export const appStoreLink = 'https://apps.apple.com/app/id6767565938';

export const appStoreProviderToken = '';

const campaignSources = new Set(['tiktok', 'instagram', 'reddit', 'x', 'site', 'email', 'qr']);

export function isAppStoreCampaignSource(source: string): boolean {
	return campaignSources.has(source);
}

export function appStoreCampaignLink(source: string | null, providerToken = appStoreProviderToken): string {
	if (source == null || !isAppStoreCampaignSource(source) || providerToken.length === 0) return appStoreLink;

	const url = new URL(appStoreLink);
	url.searchParams.set('pt', providerToken);
	url.searchParams.set('ct', source);
	url.searchParams.set('mt', '8');

	return url.href;
}
