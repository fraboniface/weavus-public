<script>
	import { languageTag } from '$lib/paraglide/runtime';
	import PrivacyEn from '$lib/legal/PrivacyEn.svelte';
	import PrivacyFr from '$lib/legal/PrivacyFr.svelte';
</script>

<div class="max-w-3xl text-justify">
	{#if languageTag() == 'fr'}
		<PrivacyFr />
	{:else}
		<PrivacyEn />
	{/if}
</div>
