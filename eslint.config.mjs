import nx from '@nx/eslint-plugin';
import prettierConfig from 'eslint-config-prettier';

/**
 * 프로젝트 사이 경계. 태그 정의는 docs/adr/0001-repo-structure.md를 따른다.
 * - scope:* 어느 앱 소속인가 / type:* 무슨 역할인가
 */
const depConstraints = [
  {
    sourceTag: 'scope:backend',
    onlyDependOnLibsWithTags: ['scope:backend', 'scope:shared'],
  },
  { sourceTag: 'scope:shared', onlyDependOnLibsWithTags: ['scope:shared'] },
];

const eslintConfig = [
  ...nx.configs['flat/base'],
  ...nx.configs['flat/typescript'],
  ...nx.configs['flat/javascript'],
  {
    ignores: [
      'apps/ios/**',
      'apps/android/**',
      '**/dist',
      '**/out-tsc',
      '**/test-output',
      '**/vitest.config.*.timestamp*',
    ],
  },
  {
    files: ['**/*.ts', '**/*.tsx', '**/*.js', '**/*.jsx'],
    rules: {
      '@nx/enforce-module-boundaries': [
        'error',
        {
          enforceBuildableLibDependency: true,
          allow: ['^.*/eslint(\\.base)?\\.config\\.[cm]?[jt]s$'],
          depConstraints,
        },
      ],
    },
  },
  // 포맷 관련 규칙은 Prettier에 맡긴다. 항상 마지막에 둔다.
  prettierConfig,
];

export default eslintConfig;
