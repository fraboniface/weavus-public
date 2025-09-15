import * as m from '$lib/paraglide/messages.js';

export interface WeavusEvent {
	title: string;
	is_group: boolean;
	centralized: boolean;
	organizers: Array<string>;
	location?: string;
	start?: string;
	end?: string;
	all_day: boolean;
	cover?: string;
	cover_thumbnail?: string;
	cover_thumbnail_width?: number;
	cover_thumbnail_height?: number;
	num_invited: number;
	num_participants: number;
	description: string;
}

export function getOrganizersString(
	organizers: string[],
	isGroup: boolean,
	//lang: string,
	maxListed: number = 3
): string {
	let organizersString = isGroup ? m.eventManagedBy() : m.eventOrganizedBy();
	organizersString = `${organizersString} ${organizers[0]}`;

	if (organizers.length > 1) {
		for (let i = 0; i < Math.min(maxListed - 1, organizers.length - 1); i++) {
			organizersString += `, ${organizers[i + 1]}`;
		}
	}

	if (organizers.length > maxListed) {
		if (organizers.length === maxListed + 1) {
			organizersString += `, ${organizers[organizers.length - 1]}`;
		} else {
			organizersString += ` ${m.eventAndWord()} ${organizers.length - maxListed} ${m.eventOthers()}`;
		}
	}

	return organizersString;
}

export function getDatesString(
	start: string | undefined,
	end: string | undefined,
	allDay: boolean
): string | null {
	let datesString: string | null = null;

	if (start) {
		const dt = new Date(start);
		datesString = formatDate(dt);
		if (!allDay) {
			datesString += ` ${formatTime(dt)}`;
		}
	}

	if (end) {
		const dt = new Date(end);
		if (datesString) {
			datesString += ` — ${formatDate(dt)}`;
		} else {
			datesString = formatDate(dt);
		}
		if (!allDay) {
			datesString += ` ${formatTime(dt)}`;
		}
	}

	return datesString;
}

function formatDate(date: Date): string {
	return date.toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
}

function formatTime(date: Date): string {
    return date.toLocaleTimeString(undefined, { hour: '2-digit', minute: '2-digit', hour12: false });
}
