import type { CustomThemeConfig } from '@skeletonlabs/tw-plugin';

export const customThemeYellow: CustomThemeConfig = {
    name: 'custom-theme-yellow',
    properties: {
        // =~= Theme Properties =~=
        "--theme-font-family-base": `system-ui`,
        "--theme-font-family-heading": `system-ui`,
        "--theme-font-color-base": "0 0 0",
        "--theme-font-color-dark": "255 255 255",
        "--theme-rounded-base": "9999px",
        "--theme-rounded-container": "8px",
        "--theme-border-base": "1px",
        // =~= Theme On-X Colors =~=
        "--on-primary": "0 0 0",
        "--on-secondary": "255 255 255",
        "--on-tertiary": "0 0 0",
        "--on-success": "0 0 0",
        "--on-warning": "0 0 0",
        "--on-error": "0 0 0",
        "--on-surface": "255 255 255",
        // =~= Theme Colors  =~=
        // primary | #ffc800 
        "--color-primary-50": "255 247 217", // #fff7d9
        "--color-primary-100": "255 244 204", // #fff4cc
        "--color-primary-200": "255 241 191", // #fff1bf
        "--color-primary-300": "255 233 153", // #ffe999
        "--color-primary-400": "255 217 77", // #ffd94d
        "--color-primary-500": "255 200 0", // #ffc800
        "--color-primary-600": "230 180 0", // #e6b400
        "--color-primary-700": "191 150 0", // #bf9600
        "--color-primary-800": "153 120 0", // #997800
        "--color-primary-900": "125 98 0", // #7d6200
        // secondary | #0037ff 
        "--color-secondary-50": "217 225 255", // #d9e1ff
        "--color-secondary-100": "204 215 255", // #ccd7ff
        "--color-secondary-200": "191 205 255", // #bfcdff
        "--color-secondary-300": "153 175 255", // #99afff
        "--color-secondary-400": "77 115 255", // #4d73ff
        "--color-secondary-500": "0 55 255", // #0037ff
        "--color-secondary-600": "0 50 230", // #0032e6
        "--color-secondary-700": "0 41 191", // #0029bf
        "--color-secondary-800": "0 33 153", // #002199
        "--color-secondary-900": "0 27 125", // #001b7d
        // tertiary | #ff00b7 
        "--color-tertiary-50": "255 217 244", // #ffd9f4
        "--color-tertiary-100": "255 204 241", // #ffccf1
        "--color-tertiary-200": "255 191 237", // #ffbfed
        "--color-tertiary-300": "255 153 226", // #ff99e2
        "--color-tertiary-400": "255 77 205", // #ff4dcd
        "--color-tertiary-500": "255 0 183", // #ff00b7
        "--color-tertiary-600": "230 0 165", // #e600a5
        "--color-tertiary-700": "191 0 137", // #bf0089
        "--color-tertiary-800": "153 0 110", // #99006e
        "--color-tertiary-900": "125 0 90", // #7d005a
        // success | #00ff48 
        "--color-success-50": "217 255 228", // #d9ffe4
        "--color-success-100": "204 255 218", // #ccffda
        "--color-success-200": "191 255 209", // #bfffd1
        "--color-success-300": "153 255 182", // #99ffb6
        "--color-success-400": "77 255 127", // #4dff7f
        "--color-success-500": "0 255 72", // #00ff48
        "--color-success-600": "0 230 65", // #00e641
        "--color-success-700": "0 191 54", // #00bf36
        "--color-success-800": "0 153 43", // #00992b
        "--color-success-900": "0 125 35", // #007d23
        // warning | #ff7400 
        "--color-warning-50": "255 234 217", // #ffead9
        "--color-warning-100": "255 227 204", // #ffe3cc
        "--color-warning-200": "255 220 191", // #ffdcbf
        "--color-warning-300": "255 199 153", // #ffc799
        "--color-warning-400": "255 158 77", // #ff9e4d
        "--color-warning-500": "255 116 0", // #ff7400
        "--color-warning-600": "230 104 0", // #e66800
        "--color-warning-700": "191 87 0", // #bf5700
        "--color-warning-800": "153 70 0", // #994600
        "--color-warning-900": "125 57 0", // #7d3900
        // error | #ff0000 
        "--color-error-50": "255 217 217", // #ffd9d9
        "--color-error-100": "255 204 204", // #ffcccc
        "--color-error-200": "255 191 191", // #ffbfbf
        "--color-error-300": "255 153 153", // #ff9999
        "--color-error-400": "255 77 77", // #ff4d4d
        "--color-error-500": "255 0 0", // #ff0000
        "--color-error-600": "230 0 0", // #e60000
        "--color-error-700": "191 0 0", // #bf0000
        "--color-error-800": "153 0 0", // #990000
        "--color-error-900": "125 0 0", // #7d0000
        // surface | #3e4c83 
        "--color-surface-50": "226 228 236", // #e2e4ec
        "--color-surface-100": "216 219 230", // #d8dbe6
        "--color-surface-200": "207 210 224", // #cfd2e0
        "--color-surface-300": "178 183 205", // #b2b7cd
        "--color-surface-400": "120 130 168", // #7882a8
        "--color-surface-500": "62 76 131", // #3e4c83
        "--color-surface-600": "56 68 118", // #384476
        "--color-surface-700": "47 57 98", // #2f3962
        "--color-surface-800": "37 46 79", // #252e4f
        "--color-surface-900": "30 37 64", // #1e2540

    }
}
