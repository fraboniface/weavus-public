<script lang="ts">
	import { page } from '$app/stores';
	import MdiLocationOn from 'virtual:icons/mdi/location-on';
	import MdiCalendarMonth from 'virtual:icons/mdi/calendar-month';
	import MdiPeople from 'virtual:icons/mdi/people';
	import MdiPerson from 'virtual:icons/mdi/person';
	import * as m from '$lib/paraglide/messages.js';

	import { getOrganizersString, getDatesString, type WeavusEvent } from '$lib/event';
	import EventInfoItem from '$lib/components/EventInfoItem.svelte';
	import GooglePlayBadge from '$lib/icons/GooglePlayBadge.svelte';
	import AppStoreBadge from '$lib/icons/AppStoreBadge.svelte';
	import WeavusIcon from '$lib/icons/WeavusIcon.svelte';

	export let data;
	const event: WeavusEvent = data.event;

	const organizersString = getOrganizersString(event.organizers, event.is_group);
	const dateString = getDatesString(event.start, event.end, event.all_day);
	const peopleString = event.is_group
		? `${event.num_invited} ${m.eventMembers()}`
		: `${event.num_participants} ${m.eventGoing()}`;

	const publicId = $page.url.pathname.split('/').pop();
</script>

<div class="flex flex-row flex-wrap justify-center gap-x-6">
	{#if event.cover != null}
		<img
			class="object-cover aspect-square w-full max-w-sm lg:max-w-md rounded-xl"
			alt="Event cover"
			src={event.cover}
		/>
	{/if}
	<div class="flex flex-col gap-3 max-w-sm">
		<h2 class="h2 font-semibold mt-6 sm:my-4">{event.title}</h2>
		<EventInfoItem Icon={MdiPerson} text={organizersString} />
		{#if !event.is_group}
			<EventInfoItem Icon={MdiCalendarMonth} text={dateString} defaultText={m.eventDefaultDate()} />
			<EventInfoItem
				Icon={MdiLocationOn}
				text={event.location}
				defaultText={m.eventDefaultLocation()}
			/>
		{/if}
		<EventInfoItem Icon={MdiPeople} text={peopleString} />
	</div>
</div>

{#if event.description != null}
	<div class="bg-primary-300 p-4 rounded-xl min-w-80 max-w-4xl">
		<h4 class="h4 font-semibold mb-2">{m.eventDescription()}</h4>
		<p class="whitespace-pre-line">{event.description}</p>
	</div>
{/if}

<div
	class="fixed bottom-0 bg-secondary-800 flex flex-row flex-wrap items-center justify-center gap-y-4 w-screen p-4"
>
	<p class="grow text-on-secondary-token text-center lg:text-left">
		{m.eventCTA()}
	</p>
	<div class="flex flew-row flex-wrap gap-4 justify-center">
		<div class="flex flex-row gap-2">
			<AppStoreBadge />
			<GooglePlayBadge />
		</div>
		<a
			href="weavus://weavus.app/e/{publicId}"
			class="h-8 w-full lg:w-auto btn variant-filled-primary"
		>
			<span class="size-6"><WeavusIcon color="white" /></span>
			<span>{m.eventOpenInApp()}</span>
		</a>
	</div>
</div>

<style lang="postcss">
	a {
		@apply text-on-primary-token hover:text-on-primary-token;
	}
</style>
