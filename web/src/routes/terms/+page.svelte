<script>
	import { languageTag } from '$lib/paraglide/runtime';
	import TermsEn from '$lib/legal/TermsEn.svelte';
	import TermsFr from '$lib/legal/TermsFr.svelte';
</script>

<div class="max-w-3xl text-justify">
	{#if languageTag() == 'fr'}
		<TermsFr />
	{:else}
		<TermsEn />
	{/if}
</div>
