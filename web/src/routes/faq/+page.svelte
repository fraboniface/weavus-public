<script lang="ts">
	import { Accordion, AccordionItem } from '@skeletonlabs/skeleton';
	import * as m from '$lib/paraglide/messages.js';

	interface faqItem {
		header: string;
		detail: string;
	}

	const generalQuestions: faqItem[] = [
		{
			header: m.faqGeneralWhatIsWeavusHeader(),
			detail: m.faqGeneralWhatIsWeavusDetail()
		},
		{
			header: m.faqGeneralWhyUseWeavusHeader(),
			detail: m.faqGeneralWhyUseWeavusDetail()
		},
		{
			header: m.faqGeneralDoINeedAnAccountHeader(),
			detail: m.faqGeneralDoINeedAnAccountDetail()
		},
		{
			header: m.faqGeneralIsItFreeHeader(),
			detail: m.faqGeneralIsItFreeDetail()
		},
		{
			header: m.faqGeneralWhereIsMyDataStoredHeader(),
			detail: m.faqGeneralWhereIsMyDataStoredDetail()
		}
	];

	const functionalQuestions: faqItem[] = [
		{
			header: m.faqFunctionalHowDoContactsWorkHeader(),
			detail: m.faqFunctionalHowDoContactsWorkDetail()
		},
		{
			header: m.faqFunctionalHowToInvitePeopleHeader(),
			detail: m.faqFunctionalHowToInvitePeopleDetail()
		},
		{
			header: m.faqFunctionalHowToManageExpensesHeader(),
			detail: m.faqFunctionalHowToManageExpensesDetail()
		},
		{
			header: m.faqFunctionalHowDoCurrenciesWorkHeader(),
			detail: m.faqFunctionalHowDoCurrenciesWorkDetail()
		}
	];
</script>

<h1 class="h1 font-semibold text-center">{m.faqTitle()}</h1>

<h3 class="h3">{m.faqGeneralSubtitle()}</h3>
<Accordion regionPanel="bg-primary-300 text-justify whitespace-pre-line" width="w-full max-w-4xl">
	{#each generalQuestions as question}
		<AccordionItem class="html-content">
			<svelte:fragment slot="iconOpen">+</svelte:fragment>
			<svelte:fragment slot="iconClosed">-</svelte:fragment>
			<svelte:fragment slot="summary">{question.header}</svelte:fragment>
			<svelte:fragment slot="content">{@html question.detail}</svelte:fragment>
		</AccordionItem>
	{/each}
</Accordion>

<h3 class="h3">{m.faqFunctionalSubtitle()}</h3>
<Accordion regionPanel="bg-primary-300 text-justify whitespace-pre-line" width="w-full max-w-4xl">
	{#each functionalQuestions as question}
		<AccordionItem>
			<svelte:fragment slot="iconOpen">+</svelte:fragment>
			<svelte:fragment slot="iconClosed">-</svelte:fragment>
			<svelte:fragment slot="summary">{question.header}</svelte:fragment>
			<svelte:fragment slot="content">{question.detail}</svelte:fragment>
		</AccordionItem>
	{/each}
</Accordion>
