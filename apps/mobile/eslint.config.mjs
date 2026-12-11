import nx from '@nx/eslint-plugin';
import baseConfig from '../../eslint.config.mjs';
import { frontendBoundaries } from '../../tools/eslint/frontend-boundaries.mjs';

const eslintConfig = [
  ...nx.configs['flat/react'],
  ...baseConfig,
  ...frontendBoundaries(import.meta.dirname, { tsconfig: 'tsconfig.app.json' }),
  {
    ignores: ['.expo', 'web-build', 'cache', 'dist', '**/out-tsc'],
  },
];

export default eslintConfig;
