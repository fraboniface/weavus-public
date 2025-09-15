<script lang="ts">
	import * as m from '$lib/paraglide/messages.js';
	import CTA from '$lib/components/CTA.svelte';
	import Features from '$lib/components/Features.svelte';
	import Mission from '$lib/components/Mission.svelte';
	import NotForYou from '$lib/components/NotForYou.svelte';
	
	const words = [m.mainMessageWeekends(), m.mainMessageVacations(), m.mainMessageParties()];
	const classes = ['text-secondary-500', 'text-success-500', 'text-primary-500'];
	let index: number = 0;
	setInterval(() => {
		index = (index + 1) % words.length;
	}, 3000);
</script>

<h1 class="h1 text-center font-bold whitespace-pre-line">
	{m.mainMessageStart()}<br /> <span class={classes[index]}>{words[index]}</span>
</h1>
<h4 class="h4 font-semibold text-center text-gray-600">{m.mainSubtitle()}</h4>

<CTA message={m.CTA1()} />

<img alt="Weavus icon" src="/icon.svg" class="h-10 hover:animate-spin" />

<Features />

<Mission />

<NotForYou />

<CTA message={m.CTA2()} />
