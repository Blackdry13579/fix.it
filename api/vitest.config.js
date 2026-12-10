import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    // Les secrets JWT sont alors fournis par src/config/env.js (mode test).
    env: { NODE_ENV: 'test' },
    testTimeout: 120_000,
    hookTimeout: 120_000,
    fileParallelism: false,
  },
});
