<script>
	import { page } from '$app/stores';
	import { languageTag } from '$lib/paraglide/runtime.js';
	import { i18n } from '../i18n';
	import WeavusLogo from '$lib/icons/WeavusLogo.svelte';

	const lang = languageTag() == 'fr' ? 'en' : 'fr';
</script>

<nav class="bg-primary-500 text-on-primary-token font-semibold">
	<div class="ms-auto me-auto flex flex-row items-center justify-between px-10 py-5 max-w-6xl">
		<div class="max-h-6 w-32 sm:w-40"><a href="/"><WeavusLogo color="white" /></a></div>
		<div class="flex flew-row gap-4">
			<a href="/faq">FAQ</a>
			<a
				href={i18n.route($page.url.pathname)}
				hreflang={lang}
				aria-current={lang === languageTag() ? 'page' : undefined}
			>
				{lang.toUpperCase()}
			</a>
		</div>
	</div>
</nav>
