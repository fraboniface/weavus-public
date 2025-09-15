<script lang="ts">
    export let height: number = 8;

    import { languageTag } from '$lib/paraglide/runtime.js';
    const lang = languageTag() == 'fr' ? 'fr' : 'us';
</script>

<a href="https://apps.apple.com/{lang}/app/weavus/id6476113374">
    <img class="h-{height}" alt="App Store link" src="/App_Store_Badge.svg" />
</a>
