<script lang="ts">
	import { TabGroup, Tab, Accordion, AccordionItem } from '@skeletonlabs/skeleton';
	import MdiCalendarMonth from 'virtual:icons/mdi/calendar-month';
	import MdiInfo from 'virtual:icons/mdi/info';
	import MdiChat from 'virtual:icons/mdi/chat';
	import MdiCheck from 'virtual:icons/mdi/check-circle';
	import MdiMoney from 'virtual:icons/mdi/euro';
	import MdiImage from 'virtual:icons/mdi/image';
	import * as m from '$lib/paraglide/messages.js'

	let index: number = 0;

	interface TabContent {
		icon: any;
		header: string;
		contentText: string;
		imageName: string;
	}

	const contents: TabContent[] = [
		{
			icon: MdiCalendarMonth,
			header: m.featuresEventsHeader(),
			contentText: m.featuresEventsContent(),
			imageName: 'events_list'
		},
		{
			icon: MdiInfo,
			header: m.featuresInfoHeader(),
			contentText: m.featuresInfoContent(),
			imageName: 'event_info'
		},
		{
			icon: MdiChat,
			header: m.featuresChatHeader(),
			contentText: m.featuresChatContent(),
			imageName: 'chat'
		},
		{
			icon: MdiCheck,
			header: m.featuresPollsHeader(),
			contentText: m.featuresPollsContent(),
			imageName: 'polls'
		},
		{
			icon: MdiMoney,
			header: m.featuresExpensesHeader(),
			contentText: m.featuresExpensesContent(),
			imageName: 'expenses'
		},
		{
			icon: MdiImage,
			header: m.featuresGalleryHeader(),
			contentText: m.featuresGalleryContent(),
			imageName: 'gallery'
		}
	];
</script>

<div class="show-large">
	<TabGroup justify="justify-center">
		{#each contents as {icon: Icon, header, contentText, imageName }, i}
			<div class="select-none">
				<Tab bind:group={index} name="tab{i}" value={i}>
					<svelte:fragment slot="lead"><Icon class="ms-auto me-auto text-gray-500" /></svelte:fragment>
					{header}
				</Tab>
			</div>
		{/each}
		<!-- Tab Panels --->
		<svelte:fragment slot="panel">
			<div class="flex flex-row items-center justify-between max-w-3xl px-6 py-2">
				<img
					class="screenshot aspect-auto -rotate-6"
					alt="App screenshot"
					src="/screenshots/{contents[index].imageName}.webp"
				/>
				<p class="w-96 text-xl font-medium whitespace-pre-line">{contents[index].contentText}</p>
			</div>
		</svelte:fragment>
	</TabGroup>
</div>

<div class="show-small">
	<Accordion>
		{#each contents as {icon: Icon, header, contentText, imageName }, i}
			<AccordionItem>
				<svelte:fragment slot="lead"><Icon class="text-gray-500" /></svelte:fragment>
				<svelte:fragment slot="summary">{header}</svelte:fragment>
				<svelte:fragment slot="content">
					<div class="flex flex-col items-center gap-2 max-w-3xl px-6 py-2">
						<p class="text-lg text-center font-medium whitespace-pre-line">{contentText}</p>
						<img
							class="screenshot w-full h-auto object-contain"
							alt="App screenshot"
							src="/screenshots/{imageName}.webp"
						/>
					</div>
				</svelte:fragment>
			</AccordionItem>
		{/each}
	</Accordion>
</div>

<style>
	/* `contents` prevents wrapper from affecting layout */
	.show-small {
		display: none;
	}
	.show-large {
		display: contents;
	}

	@media (max-width: 768px) {
		.show-small {
			display: contents;
		}
		.show-large {
			display: none;
		}
	}

	.screenshot {
		max-height: 32rem;
	}
</style>
