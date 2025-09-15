import { join } from 'path'
import type { Config } from 'tailwindcss'
import forms from '@tailwindcss/forms';
import typography from '@tailwindcss/typography';
import { skeleton } from '@skeletonlabs/tw-plugin';
import { customThemeYellow } from './src/custom_theme_yellow'
import { customThemeOrange } from './src/custom_theme_orange'
import { customThemeOld } from './src/custom_theme_old'

export default {
	darkMode: 'class',
	content: ['./src/**/*.{html,js,svelte,ts}', join(require.resolve('@skeletonlabs/skeleton'), '../**/*.{html,js,svelte,ts}')],
	theme: {
		extend: {},
	},
	plugins: [
		forms,
		typography,
		skeleton({
			themes: {
				custom: [
					customThemeYellow,
					customThemeOrange,
					customThemeOld
				],
			},
		}),
	],
} satisfies Config;
