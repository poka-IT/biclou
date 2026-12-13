// App screenshots, 1080 x 2400 PNG files in src/assets/screens/. Replace a
// file with a real capture of the same name: the build resizes it and
// serves AVIF and WebP. The alt text describes the real capture.
import type { ImageMetadata } from 'astro';

const files = import.meta.glob<{ default: ImageMetadata }>('../assets/screens/*.png', {
  eager: true,
});

export const screens = {
  carte: "La carte de Biclou : les stations avec leur nombre de vélos, et la fiche de la station la plus proche avec ses vélos mécaniques, électriques et ses places libres.",
  'carte-clair': 'La carte de Biclou en thème clair.',
  station: "La fiche d'une station : la liste des vélos à la borne, avec le type, la batterie et l'avis des usagers.",
  itineraire: "Un trajet planifié : la marche jusqu'à la station de départ, le trajet à vélo, puis la station d'arrivée et ses places libres.",
  liberer: "L'écran de libération : le vélo choisi, la borne, et le bouton à glisser pour le libérer.",
  trajet: "Le trajet en cours : la station d'arrivée prévue et ses places libres, avec une autre station proposée si elle se remplit.",
  'fin-trajet': "L'écran de fin de trajet : vélo bien raccroché, durée, coût et points gagnés, puis l'avis sur le vélo.",
  ami: "La location d'un vélo pour un ami : le nombre de vélos et le ticket pris pour le vélo de l'ami.",
  ville: 'Le choix de la ville parmi les services Cyclocity.',
} as const;

export type ScreenName = keyof typeof screens;

export function screen(name: ScreenName): { src: ImageMetadata; alt: string } {
  const file = files[`../assets/screens/${name}.png`];
  if (!file) throw new Error(`Missing screenshot src/assets/screens/${name}.png`);
  return { src: file.default, alt: screens[name] };
}
