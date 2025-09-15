<script lang="ts">
    export let Icon;
    export let text: string | null | undefined;
    export let defaultText: string | undefined = undefined;
</script>

<div class="flex flew-row items-center gap-2 opacity-{text ? 100 : 60}">
    <svelte:component this={Icon} class="size-6 shrink-0 text-tertiary-800" />
    <p> {text || defaultText}</p>
</div>