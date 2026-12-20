import next from '@next/eslint-plugin-next'
import ts from 'typescript-eslint'

export default [
  { ignores: ['**/.next/**', '**/.expo/**', '**/dist/**', '**/coverage/**', '**/next-env.d.ts'] },
  ...ts.configs.recommended,
  {
    files: ['apps/web/app/**/*.tsx'],
    plugins: { '@next/next': next },
    settings: { next: { rootDir: 'apps/web/' } },
    rules: { ...next.configs.recommended.rules, ...next.configs['core-web-vitals'].rules },
  },
]
