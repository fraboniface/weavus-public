import { error } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';
import { getDatesString, type WeavusEvent } from '$lib/event.js';
import type { SeoMetadata } from '$lib/seo';

export const load: PageServerLoad = async ({ fetch,  params }) => {
    const apiUrl = "https://api.weavus.app";
    const endpointUrl = `${apiUrl}/web/${params.eventId}`;
    const response = await fetch(endpointUrl);
    if (!response.ok) {
        throw error(response.status);
    }
    const event: WeavusEvent = await response.json();

    const dateString = getDatesString(event.start, event.end, event.all_day);

    let ogTitle = event.title;
	if (dateString) {
		ogTitle = `${ogTitle} | ${dateString}`;
	}
	if (event.location) {
		ogTitle = `${ogTitle} | ${event.location}`;
	}

    let imageFormat = 'image/jpeg';
	if (event.cover != null) {
		if (event.cover.endsWith('png')) {
			imageFormat = 'image/png';
		} else if (event.cover.endsWith('gif')) {
			imageFormat = 'image/gif';
		}
	}

    const seo: SeoMetadata = {
        title: ogTitle,
        description: event.description,
        imageUrl: event.cover_thumbnail,
        imageFormat: imageFormat,
        imageWidth: event.cover_thumbnail_width?.toString(),
        imageHeight: event.cover_thumbnail_height?.toString()
    }

    return {
        event: event,
        seo: seo
    }
}