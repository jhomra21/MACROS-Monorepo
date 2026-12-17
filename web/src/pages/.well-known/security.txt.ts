import type { APIRoute } from 'astro';
import { site } from '../../data/site';
import { absoluteURL } from '../../lib/seo';
import { createSecurityTxt } from '../../lib/security-txt';

export const prerender = true;

export const GET: APIRoute = () => createSecurityTxt(
	site.supportEmail,
	absoluteURL('/.well-known/security.txt'),
);
