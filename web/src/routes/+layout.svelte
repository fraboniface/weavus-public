<script lang="ts">
	import { ParaglideJS } from '@inlang/paraglide-sveltekit';
	import { i18n } from '$lib/i18n';
	import { page } from '$app/stores';

	import '../app.postcss';
	// Floating UI for Popups
	import { computePosition, autoUpdate, flip, shift, offset, arrow } from '@floating-ui/dom';
	import { storePopup } from '@skeletonlabs/skeleton';

	import * as m from '$lib/paraglide/messages.js';

	import Navbar from '$lib/components/Navbar.svelte';
	import Footer from '$lib/components/Footer.svelte';

	storePopup.set({ computePosition, autoUpdate, flip, shift, offset, arrow });
</script>

<svelte:head>
	<title>Weavus - {$page.data.seo?.title || m.seoTitle()}</title>
	<meta property="og:title" content="Weavus - {$page.data.seo?.title || m.seoTitle()}" />
	<meta property="og:description" content="{$page.data.seo?.description || m.seoDescription()}" />
	<meta property="og:image" content="{$page.data.seo?.imageUrl || `https://${$page.url.host}/cover.png`}" />
	<meta property="og:image:type" content="{$page.data.seo?.imageFormat || 'image/png'}" />
	<meta property="og:image:width" content="{$page.data.seo?.imageWidth || '1024'}" />
	<meta property="og:image:height" content="{$page.data.seo?.imageHeight || '500'}" />
	<meta name="twitter:card" content="summary_large_image" />
</svelte:head>

<ParaglideJS {i18n}>
	<Navbar />

	<main class="flex flex-col flex-1 items-center gap-y-10 p-10">
		<slot />
	</main>

	<Footer />
</ParaglideJS>
