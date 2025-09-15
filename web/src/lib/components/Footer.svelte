<script lang="ts">
	import * as m from '$lib/paraglide/messages.js';
</script>

<footer class="ms-auto me-auto mt-4 p-6 flex flex-col items-center gap-2">
	<p>© Weavus 2024 {m.footerAllRights()}</p>
	<div class="flex flex-row flex-wrap gap-x-4 gap-y-2 justify-center">
		<a href="/privacy" class="underline">{m.footerPrivacy()}</a>
		<a href="/terms" class="underline">{m.footerTerms()}</a>
	</div>
</footer>
