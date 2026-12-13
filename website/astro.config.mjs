// @ts-check
import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://biclou-city.fr',
  output: 'static',
  trailingSlash: 'always',
  build: {
    format: 'directory',
  },
  // No prefetch, no client router: the site ships no JavaScript.
  prefetch: false,
  devToolbar: { enabled: false },
});
