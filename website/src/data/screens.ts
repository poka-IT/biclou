// App screenshots, 1080 x 2400 PNG files in src/assets/screens/, made by
// tool/screenshots/capture.sh (fictional account, public stations of
// Toulouse). The build resizes them and serves AVIF and WebP. Each alt text
// describes its capture: update it when a capture changes.
import type { ImageMetadata } from 'astro';

const files = import.meta.glob<{ default: ImageMetadata }>('../assets/screens/*.png', {
  eager: true,
});

export const screens = {
  carte: "La carte de Biclou : les stations avec leur nombre de vélos, et la fiche de la station la plus proche avec ses vélos mécaniques, électriques et ses places libres.",
  'carte-clair': 'La carte de Biclou en thème clair.',
  station: "La fiche d'une station ouverte : ses vélos, ses places, puis la liste des vélos à la borne avec le type, la batterie et l'avis des usagers.",
  itineraire: "Un trajet planifié vers le Muséum : la durée et l'heure d'arrivée, l'itinéraire sur la carte, la station de départ et ses vélos, la station d'arrivée et ses places libres.",
  liberer: "L'écran de libération : le vélo choisi, la borne, l'abonnement utilisé et le bouton à glisser pour le libérer.",
  trajet: "Le trajet en cours : le chronomètre, la station d'arrivée prévue qui se remplit, et une autre station proposée avec ses places libres.",
  'fin-trajet': "L'écran de fin de trajet : vélo bien raccroché, station et borne, durée, coût et itinéraire estimé sur la carte, puis l'avis sur le vélo.",
  ami: "Le vélo d'un ami : le ticket prêt sur le compte, le vélo choisi à la borne et le bouton à glisser pour libérer le vélo de l'ami.",
  ville: 'La liste des villes Cyclocity, avec Lyon et Toulouse où le compte est connecté.',
} as const;

export type ScreenName = keyof typeof screens;

export function screen(name: ScreenName): { src: ImageMetadata; alt: string } {
  const file = files[`../assets/screens/${name}.png`];
  if (!file) throw new Error(`Missing screenshot src/assets/screens/${name}.png`);
  return { src: file.default, alt: screens[name] };
}
