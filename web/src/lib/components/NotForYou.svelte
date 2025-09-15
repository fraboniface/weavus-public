<script lang="ts">
	import * as m from '$lib/paraglide/messages.js';
	
	interface NotForYouItem {
		header: String;
		footer: String;
	}

	const items: Array<NotForYouItem> = [
		{
			header: m.nfyHeaderAdds(),
			footer: m.nfyContentAdds(),
		},
		{
			header: m.nfyHeaderJuggle(),
			footer: m.nfyContentJuggle()
		},
		{
			header: m.nfyHeaderPrivacy(),
			footer: m.nfyContentPrivacy()
		},
		{
			header: m.nfyHeaderPhone(),
			footer: m.nfyContentPhone()
		},
		{
			header: m.nfyHeaderPhotos(),
			footer: m.nfyContentPhotos()
		},
		{
			header: m.nfyHeaderInfos(),
			footer: m.nfyContentInfos()
		},
		{
			header: m.nfyHeaderAddict(),
			footer: m.nfyContentAddict()
		},
		{
			header: m.nfyHeaderMeta(),
			footer: m.nfyContentMeta()
		}
	];

    const colors: Array<string> = ['bg-primary-200', 'bg-secondary-200', 'bg-tertiary-200', 'bg-success-200', 'bg-warning-200', 'bg-error-200',]
    const rot: Array<string> = ['-rotate-6', 'rotate-6'];
</script>

<div class="w-screen flex flex-col gap-8">
	<h2 class="h2 font-semibold text-center"><span class="text-primary-500">{ m.nfyWarningStart()} </span>{ m.nfyWarningEnd()}</h2>

	<div class="flex gap-4 overflow-x-auto scroll-px-4 snap-x snap-mandatory scroll-smooth px-4 py-6">
		{#each items as item, i}
			<div class="snap-start shrink-0 card flex flex-col gap-4 justify-between w-72 px-2 {colors[i%colors.length]} {rot[i%rot.length]}">
				<header class="card-header font-semibold text-xl">{item.header}</header>
				<footer class="card-footer">{item.footer}</footer>
			</div>
		{/each}
	</div>
</div>
