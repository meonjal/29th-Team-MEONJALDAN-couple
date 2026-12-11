import nx from '@nx/eslint-plugin';
import prettierConfig from 'eslint-config-prettier';

/**
 * 프로젝트 사이 경계. 태그 정의는 docs/adr/0001-repo-structure.md를 따른다.
 * - scope:* 어느 앱 소속인가 / type:* 무슨 역할인가
 */
const depConstraints = [
  // scope: 자기 scope와 shared만 import한다.
  {
    sourceTag: 'scope:mobile',
    onlyDependOnLibsWithTags: ['scope:mobile', 'scope:shared'],
  },
  {
    sourceTag: 'scope:backend',
    onlyDependOnLibsWithTags: ['scope:backend', 'scope:shared'],
  },
  { sourceTag: 'scope:shared', onlyDependOnLibsWithTags: ['scope:shared'] },

  // 백엔드는 프론트 전용 패키지를 쓰지 않는다.
  { sourceTag: 'scope:backend', notDependOnLibsWithTags: ['type:api-client'] },

  // type: 패키지는 util만 import한다.
  {
    sourceTag: 'type:app',
    onlyDependOnLibsWithTags: ['type:api-client', 'type:util'],
  },
  { sourceTag: 'type:api-client', onlyDependOnLibsWithTags: ['type:util'] },
  { sourceTag: 'type:util', onlyDependOnLibsWithTags: ['type:util'] },
];

const eslintConfig = [
  ...nx.configs['flat/base'],
  ...nx.configs['flat/typescript'],
  ...nx.configs['flat/javascript'],
  {
    ignores: [
      '**/dist',
      '**/out-tsc',
      '**/test-output',
      '**/vitest.config.*.timestamp*',
      'packages/api-client/src/generated/**',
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
