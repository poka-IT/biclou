// The one file to edit when a store listing opens, a link changes or the
// publisher's identity is known. Pages and components read everything here.

export const site = {
  name: 'Biclou',
  url: 'https://biclou-city.fr',
  promise: "Un vélo au départ, une place à l'arrivée.",
  description:
    "Biclou, l'application libre et gratuite des vélos en libre-service Cyclocity de 20 villes, dont vélôToulouse : carte en direct, trajet planifié de station en station, vélo libéré d'un glissement.",
  repo: 'https://github.com/poka-IT/biclou',
  issues: 'https://github.com/poka-IT/biclou/issues',
  newIssue: 'https://github.com/poka-IT/biclou/issues/new',
  license: 'GPL-3.0',
  licenseUrl: 'https://www.gnu.org/licenses/gpl-3.0.html',
};

/**
 * Download channels, in display order.
 *
 * `status: 'available'` shows a link to `href`; `status: 'soon'` shows a
 * disabled "bientôt" button and ignores `href`. To open a store, set its
 * status to 'available' and fill in its URL.
 */
export type Download = {
  id: 'apk' | 'play' | 'appstore' | 'fdroid';
  label: string;
  detail: string;
  status: 'available' | 'soon';
  href: string;
};

export const downloads: Download[] = [
  {
    id: 'apk',
    label: 'Télécharger pour Android',
    detail: 'Fichier APK, sur GitHub',
    status: 'available',
    href: 'https://github.com/poka-IT/biclou/releases/latest',
  },
  {
    id: 'play',
    label: 'Google Play',
    detail: 'Android',
    status: 'soon',
    href: '',
  },
  {
    id: 'appstore',
    label: 'App Store',
    detail: 'iPhone',
    status: 'soon',
    href: '',
  },
  {
    id: 'fdroid',
    label: 'F-Droid',
    detail: 'Android, catalogue libre',
    status: 'soon',
    href: '',
  },
];

/**
 * Publisher shown on the legal pages. Unknown for now: the bracketed
 * values are placeholders and must be replaced before the stores review
 * the privacy policy.
 */
export const publisher = {
  name: "[Nom de l'éditeur]",
  address: '[Adresse]',
  contact: '[Contact]',
  director: "[Nom du directeur de la publication]",
};

/** Date of the privacy policy and the legal notice, shown on the pages. */
export const legalDates = {
  privacy: '2026-12-13',
  legal: '2026-12-13',
};
