// One prerendered file per chain, so a page fetches only the chain the visitor picks.
import type { APIRoute, GetStaticPaths } from 'astro';
import { chainData, chainIds } from '../../lib/order-finder/chains';

export const getStaticPaths: GetStaticPaths = () => chainIds.map((chain) => ({ params: { chain } }));

export const GET: APIRoute = ({ params }) => new Response(JSON.stringify(chainData(params.chain ?? '')), {
	headers: { 'Content-Type': 'application/json; charset=utf-8' },
});
