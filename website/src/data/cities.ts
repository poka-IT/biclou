// The 20 public Cyclocity contracts Biclou lists. Source: docs/api.md §8.1
// (`GET /contracts`, captured 2026-12-12) and §8.2. `jcdecauxbike`, the
// operator's demo contract, is hidden by the app (`Contract._hidden`).
// `city` follows `Contract.cityName`, `service` the API's `commercialName`,
// `site` the contract's `url`. `mapOnly`: no `keycloak.enabled` feature, so
// the app shows the map without accounts (`Contract.supportsAccounts`).

export type City = {
  id: string;
  city: string;
  service: string;
  country: string;
  site: string;
  mapOnly?: boolean;
};

export const cities: City[] = [
  { id: 'amiens', city: 'Amiens', service: 'Velam', country: 'France', site: 'https://velam.amiens.fr/' },
  { id: 'besancon', city: 'Besançon', service: 'Ginko VéloCité', country: 'France', site: 'https://velocite.ginko.voyage/' },
  { id: 'cergy', city: 'Cergy', service: 'vélO2', country: 'France', site: 'https://velo2.cyclocity.fr/' },
  { id: 'lyon', city: 'Lyon', service: 'Vélov', country: 'France', site: 'https://velov.grandlyon.com/' },
  { id: 'mulhouse', city: 'Mulhouse', service: 'Compte Mobilité', country: 'France', site: 'https://www.compte-mobilite.fr/', mapOnly: true },
  { id: 'nancy', city: 'Nancy', service: "vélOstan'lib", country: 'France', site: 'https://www.velostanlib.fr/' },
  { id: 'nantes', city: 'Nantes', service: 'Naolib', country: 'France', site: 'https://velo.naolib.fr/' },
  { id: 'toulouse', city: 'Toulouse', service: 'vélôToulouse', country: 'France', site: 'https://velotoulouse.tisseo.fr/' },
  { id: 'bruxelles', city: 'Bruxelles', service: 'Villo!', country: 'Belgique', site: 'https://www.villo.be/' },
  { id: 'namur', city: 'Namur', service: 'Li Bia Velo', country: 'Belgique', site: 'https://www.libiavelo.be/' },
  { id: 'seville', city: 'Séville', service: 'Sevici', country: 'Espagne', site: 'https://www.sevici.es/' },
  { id: 'valence', city: 'Valence', service: 'Valenbisi', country: 'Espagne', site: 'https://www.valenbisi.es/' },
  { id: 'dublin', city: 'Dublin', service: 'dublinbikes', country: 'Irlande', site: 'https://www.dublinbikes.ie/' },
  { id: 'luxembourg', city: 'Luxembourg', service: "vel'OH!", country: 'Luxembourg', site: 'https://myveloh.lu/' },
  { id: 'vilnius', city: 'Vilnius', service: 'Cyclocity', country: 'Lituanie', site: 'https://www.cyclocity.lt/' },
  { id: 'lillestrom', city: 'Lillestrøm', service: 'Bysykkel', country: 'Norvège', site: 'https://www.bysykkel.org/' },
  { id: 'ljubljana', city: 'Ljubljana', service: 'BicikeLJ', country: 'Slovénie', site: 'https://www.bicikelj.si/' },
  { id: 'maribor', city: 'Maribor', service: 'MBajk', country: 'Slovénie', site: 'https://www.mbajk.si/' },
  { id: 'lund', city: 'Lund', service: 'Lundahoj', country: 'Suède', site: 'https://www.lundahoj.se/' },
  { id: 'toyama', city: 'Toyama', service: 'CyclOcity', country: 'Japon', site: 'https://www.cyclocity.jp/' },
];

const byName = (a: City, b: City) => a.city.localeCompare(b.city, 'fr');

/** Two groups for display: France, then the other countries, each by city name. */
export function cityGroups(): { title: string; showCountry: boolean; cities: City[] }[] {
  return [
    { title: 'France', showCountry: false, cities: cities.filter((c) => c.country === 'France').sort(byName) },
    { title: 'Europe et Japon', showCountry: true, cities: cities.filter((c) => c.country !== 'France').sort(byName) },
  ];
}
