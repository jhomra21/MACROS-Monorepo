export function createSecurityTxt(contactEmail: string, canonicalURL: string): Response {
	return new Response([
		`Contact: mailto:${contactEmail}`,
		// A fixed annual review date keeps this prerendered file reproducible.
		'Expires: 2027-12-16T00:00:00.000Z',
		'Preferred-Languages: en',
		`Canonical: ${canonicalURL}`,
		'',
	].join('\n'), {
		headers: { 'Content-Type': 'text/plain; charset=utf-8' },
	});
}
