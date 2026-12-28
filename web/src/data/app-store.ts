export const appStoreLink = 'https://apps.apple.com/app/id6767565938';

export const appStoreProviderToken = '128881288';

const appStoreCampaignBaseLink = 'https://apps.apple.com/app/apple-store/id6767565938';

const campaignSources = new Set(['tiktok', 'instagram', 'reddit', 'x', 'site', 'email', 'qr', 'orderfinder']);

export function isAppStoreCampaignSource(source: string): boolean {
	return campaignSources.has(source);
}

export function appStoreCampaignLink(source: string | null, providerToken = appStoreProviderToken): string {
	if (source == null || !isAppStoreCampaignSource(source) || providerToken.length === 0) return appStoreLink;

	const url = new URL(appStoreCampaignBaseLink);
	url.searchParams.set('pt', providerToken);
	url.searchParams.set('ct', source);
	url.searchParams.set('mt', '8');

	return url.href;
}
