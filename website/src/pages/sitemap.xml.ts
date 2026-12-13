import type { APIRoute } from 'astro';
import { legalDates, site } from '../config';

// Five pages: a hand-written sitemap beats an integration to keep updated.
const pages = [
  { path: '/', priority: '1.0' },
  { path: '/support/', priority: '0.6' },
  { path: '/suppression-compte/', priority: '0.4' },
  { path: '/confidentialite/', priority: '0.5', lastmod: legalDates.privacy },
  { path: '/mentions-legales/', priority: '0.3', lastmod: legalDates.legal },
];

export const GET: APIRoute = () => {
  const urls = pages
    .map((p) =>
      [
        '  <url>',
        `    <loc>${new URL(p.path, site.url).href}</loc>`,
        p.lastmod ? `    <lastmod>${p.lastmod}</lastmod>` : null,
        `    <priority>${p.priority}</priority>`,
        '  </url>',
      ]
        .filter(Boolean)
        .join('\n'),
    )
    .join('\n');
  const body = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls}\n</urlset>\n`;
  return new Response(body, { headers: { 'Content-Type': 'application/xml; charset=utf-8' } });
};
