<script lang="ts">
	import AppStoreBadge from '$lib/icons/AppStoreBadge.svelte';
	import GooglePlayBadge from '$lib/icons/GooglePlayBadge.svelte';

	export let message: string;
</script>

<div class="card py-6 px-10 bg-secondary-500 w-11/12 sm:w-96 flex flex-col items-center gap-6">
	<h5 class="h5 font-semibold text-on-primary-token text-center">{message}</h5>
	<div class="flex flex-row flex-wrap gap-2 items-center justify-center">
		<AppStoreBadge />
		<GooglePlayBadge />
	</div>
</div>
