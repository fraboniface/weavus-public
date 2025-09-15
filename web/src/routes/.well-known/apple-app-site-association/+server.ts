import { json } from '@sveltejs/kit';
import type { RequestHandler } from '@sveltejs/kit';

export const GET: RequestHandler = async ({ fetch }): Promise<Response> => {
	const response = await fetch('/.well-known/apple-app-site-association.json');
  const aasa = await response.json();
	return json(aasa);
};
