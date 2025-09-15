import type { PageLoad } from './$types';
import * as m from '$lib/paraglide/messages.js';
import type { SeoMetadata } from '$lib/seo';

export const load: PageLoad = () => {
	const seo: SeoMetadata = {
		title: m.footerPrivacy(),
		description: m.seoPrivacyDescription()
	};
	return {
		seo: seo
	};
};
