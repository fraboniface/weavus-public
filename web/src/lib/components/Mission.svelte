<script>
	import { Accordion, AccordionItem } from '@skeletonlabs/skeleton';
	import * as m from '$lib/paraglide/messages.js';
</script>

<div class="bg-black w-screen grow p-10 flex flex-col items-center gap-10">
	<h2 class="h2 text-white text-center font-semibold">
		{ m.missionStart()}
		<span class="text-tertiary-500 font-bold">{ m.missionEnd()}</span>
	</h2>

    <p class="text-white text-center text-lg">{ m.missionSubtitle()}</p>

	<div class="card p-6 bg-black w-11/12 sm:w-96 border border-2 border-tertiary-500 flex flex-col items-center gap-4">
        <h4 class="h4 font-semibold text-white">{ m.missionPrinciples()}</h4>
		<Accordion class="text-white text-justify">
			<AccordionItem>
				<!-- <svelte:fragment slot="lead">(icon)</svelte:fragment> -->
				<svelte:fragment slot="summary">{ m.missionHeader1() }</svelte:fragment>
				<svelte:fragment slot="content">{ m.missionContent1()}</svelte:fragment>
			</AccordionItem>
            <AccordionItem>
				<!-- <svelte:fragment slot="lead">(icon)</svelte:fragment> -->
				<svelte:fragment slot="summary">{ m.missionHeader2()}</svelte:fragment>
				<svelte:fragment slot="content">{ m.missionContent2()}</svelte:fragment>
			</AccordionItem>
            <AccordionItem>
				<!-- <svelte:fragment slot="lead">(icon)</svelte:fragment> -->
				<svelte:fragment slot="summary">{ m.missionHeader3()}</svelte:fragment>
				<svelte:fragment slot="content">{ m.missionContent3()}</svelte:fragment>
			</AccordionItem>
		</Accordion>
	</div>
</div>
