// Daytime data for the screenshots (tool/screenshots/capture.sh). The
// stations are the public catalogue of Toulouse within 2 km of the Capitole
// (GBFS station_information, read on 2026-12-13); their counts and bikes are
// made up, plausible for a weekday morning. No account data.

import 'dart:math';

import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/station_names.dart';
import 'package:latlong2/latlong.dart';

/// Where the user stands: Place du Capitole.
const demoHere = LatLng(43.60445, 1.44395);

/// The station of the captures: the nearest to [demoHere].
const demoStation = 2;

/// Muséum de Toulouse, the destination of the planned trip.
const demoDestination = LatLng(43.59372, 1.44912);

/// The arrival station the planner picks, next to [demoDestination].
const demoArrival = 67;

/// The station proposed when [demoArrival] fills up.
const demoArrivalElsewhere = 113;

/// Counts fixed for the story of the captures, by station number.
const demoCounts = <int, Availability>{
  2: Availability(mechanical: 6, electrical: 3, stands: 14),
  1: Availability(mechanical: 4, electrical: 2, stands: 12),
  6: Availability(mechanical: 9, electrical: 1, stands: 8),
  67: Availability(mechanical: 5, electrical: 2, stands: 13),
  113: Availability(mechanical: 3, electrical: 1, stands: 15),
};

/// [demoCounts] once [demoArrival] has filled up during the ride.
final demoCountsRiding = <int, Availability>{
  ...demoCounts,
  67: const Availability(mechanical: 18, electrical: 2, stands: 1),
};

/// Stations with a card terminal (GBFS `rental_methods`, same reading).
const _terminals = {2, 11, 17, 23, 28, 32, 36, 46, 58, 61, 68, 75, 78, 88, 96, 130, 133, 134, 197};

/// The stations with [counts] where set, plausible counts elsewhere. The
/// same seed gives the same map on every run.
List<Station> demoStations([Map<int, Availability> counts = demoCounts]) {
  final random = Random(2026);
  return [
    for (final r in _rows)
      _station(r, _plausible(r.$6, random), counts[r.$1]),
  ];
}

Availability _plausible(int capacity, Random random) {
  final bikes = (capacity * (0.15 + random.nextDouble() * 0.5)).round();
  final electrical = (bikes * random.nextDouble() * 0.45).round();
  final broken = random.nextInt(3);
  return Availability(
    mechanical: bikes - electrical,
    electrical: electrical,
    stands: max(0, capacity - bikes - broken),
  );
}

Station _station(_Row r, Availability plausible, Availability? fixed) {
  final counts = fixed ?? plausible;
  return Station(
    id: 'demo-${r.$1}',
    number: r.$1,
    rawName: r.$2,
    name: prettyStationName(r.$2),
    address: prettyAddress(r.$3),
    position: LatLng(r.$4, r.$5),
    open: true,
    connected: true,
    maintenance: false,
    active: true,
    bonus: false,
    hasOverflow: false,
    paymentTerminal: _terminals.contains(r.$1),
    capacity: r.$6,
    overflowCapacity: 0,
    main: counts,
    overflow: const Availability(),
    lastReport: null,
    renting: true,
    returning: true,
  );
}

/// The bikes docked at [station]: the full list at [demoStation], a few
/// elsewhere.
List<Bike> demoBikes(int station) {
  if (station != demoStation) {
    return [
      _bike(20431, station, stand: 3, rating: 92.5, count: 12),
      _bike(41877, station, stand: 9, battery: 76, rating: 88.0, count: 9),
    ];
  }
  return [
    _bike(20186, station, stand: 1, rating: 96.7, count: 31),
    _bike(42565, station, stand: 4, battery: 91, rating: 97.1, count: 14),
    _bike(20811, station, stand: 6, rating: 94.4, count: 18),
    _bike(51810, station, stand: 8, battery: 84, rating: 89.3, count: 15),
    _bike(20947, station, stand: 11, rating: 90.0, count: 20),
    _bike(41262, station, stand: 13, battery: 58, rating: 100, count: 6),
    _bike(20354, station, stand: 15, rating: 86.2, count: 29),
    _bike(20702, station, stand: 19, rating: 82.0, count: 11),
    _bike(20588, station, stand: 22, rating: 0, count: 0),
  ];
}

Bike _bike(int number, int station, {int? stand, int? battery, double? rating, int count = 0}) =>
    Bike(
      id: 'demo-bike-$number',
      number: number,
      type: battery == null ? BikeType.mechanical : BikeType.electrical,
      stationNumber: station,
      standNumber: stand,
      status: BikeStatus.available,
      isReserved: false,
      batteryPercent: battery,
      batteryLevel: battery == null ? null : (battery / 25).ceil(),
      rating: count == 0 ? null : rating,
      ratingCount: count,
      lastRatingAt: null,
      checked: false,
      lastSeen: null,
    );

/// The 20 public contracts and the hidden demo one, as `GET /contracts`
/// lists them (docs/api.md §8.1). Toulouse carries its real features.
List<Map<String, Object?>> demoContracts() => [
  for (final (id, name, commercial, lat, lng) in _contracts)
    {
      'id': id,
      'name': name,
      'commercialName': commercial,
      'url': 'https://example.invalid/',
      'geoPosition': {'latitude': '$lat', 'longitude': '$lng'},
      'features': [
        for (final e in _features(name).entries)
          {
            'name': e.key,
            'active': true,
            'parameter': {'name': e.key, 'value': e.value},
          },
      ],
    },
];

Map<String, String> _features(String contract) => switch (contract) {
  'toulouse' => const {
    'BATTERY.HIGH.THRESHOLD.ELECTRICAL': '60',
    'BATTERY.LOW.THRESHOLD.ELECTRICAL': '10',
    'bike.booking.duration': '900',
    'bike.release.distance': '200',
    'default.short.term.offer.id': '1100801',
    'keycloak.enabled': 'true',
    'news.activated.onmobile': 'true',
    'qrcode.scan.enabled': 'true',
  },
  'mulhouse' => const {},
  _ => const {'keycloak.enabled': 'true'},
};

const _contracts = <(int, String, String, double, double)>[
  (10001, 'toulouse', 'vélôToulouse', 43.604652, 1.444209),
  (1, 'lyon', 'Vélov', 45.758436, 4.8537),
  (2, 'amiens', 'Velam', 49.894, 2.2957),
  (3, 'besancon', 'Ginko VéloCité', 47.2378, 6.0241),
  (4, 'cergy', 'vélO2', 49.0364, 2.0761),
  (580, 'mulhouse', 'Compte Mobilité', 47.746632, 7.337686),
  (6, 'nancy', "vélOstan'lib", 48.6921, 6.1844),
  (7, 'nantes', 'Naolib', 47.2184, -1.5536),
  (8, 'bruxelles', 'Villo!', 50.8503, 4.3517),
  (9, 'namur', 'Li Bia Velo', 50.4674, 4.8718),
  (10, 'seville', 'Sevici', 37.3891, -5.9845),
  (11, 'valence', 'Valenbisi', 39.4699, -0.3763),
  (12, 'dublin', 'dublinbikes', 53.3498, -6.2603),
  (13, 'luxembourg', "vel'OH!", 49.6116, 6.1319),
  (14, 'vilnius', 'Cyclocity', 54.6872, 25.2797),
  (15, 'lillestrom', 'Bysykkel', 59.9550, 11.0492),
  (16, 'ljubljana', 'BicikeLJ', 46.0569, 14.5058),
  (17, 'maribor', 'MBajk', 46.5547, 15.6459),
  (18, 'lund', 'Lundahoj', 55.7047, 13.1910),
  (10002, 'toyama', 'CyclOcity', 36.7024, 137.2127),
  (1021, 'jcdecauxbike', 'JCDecaux Bike', 43.2879, 5.4418),
];

typedef _Row = (int number, String raw, String address, double lat, double lng, int capacity);

const _rows = <_Row>[
  (2, '00002 - LAFAYETTE', '21 RUE LAFAYETTE', 43.604885, 1.445306, 24),
  (1, "00001 - POIDS DE L'HUILE", "12 RUE DU POIDS DE L'HUILE", 43.60419, 1.445475, 19),
  (6, '00006 - LOIS - CAPITOLE', '10 RUE DES LOIS', 43.605161, 1.442323, 18),
  (3, '00003 - ALSACE-LORRAINE - POMME', '62 RUE DE LA POMME', 43.603302, 1.445454, 18),
  (7, '00007 - PLACE VICTOR HUGO', '6 RUE DU REMPART VILLENEUVE', 43.605777, 1.446507, 25),
  (4, '00004 - GAMBETTA - STE-URSULE', '15 RUE SAINTE-URSULE', 43.602671, 1.442031, 20),
  (13, 'LOIS - ESQUILE', '1 RUE DE L ESQUILE', 43.606146, 1.44135, 15),
  (12, 'PARGAMINIÈRES - LAKANAL', '66 RUE PARGAMINIERES', 43.60459, 1.44002, 11),
  (14, '00014 - PÉRIGORD', '26 RUE DE PERIGORD', 43.60742, 1.444699, 17),
  (8, '00008 - VIDAL - SAINT-JÉRÔME', '19 RUE PAUL VIDAL', 43.603205, 1.448118, 25),
  (17, '00017 - STRASBOURG - AUSTERLITZ', '7 BD DE STRASBOURG', 43.606499, 1.44769, 23),
  (18, '00018 - STRASBOURG - JAURÈS', '4 BD DE STRASBOURG', 43.606346, 1.44813, 24),
  (32, '00032 - MUSEE SAINT-RAYMOND', '2 PLACE SAINT-SERNIN', 43.607608, 1.441304, 12),
  (11, '00011 - PLACE DE LA DAURADE', '2 PL DE LA DAURADE', 43.601888, 1.440368, 23),
  (16, 'STRASBOURG - BAYARD', '32 BD DE STRASBOURG', 43.607847, 1.446666, 21),
  (19, '00019 - CARNOT - PÉRI', '1 RUE DES 7 TROUBADOURS', 43.605571, 1.449297, 24),
  (20, '00020 - CARNOT - TROIS JOURNÉES', '69 BD LAZARE CARNOT', 43.604677, 1.449586, 26),
  (33, '00033 - ST-BERNARD - BERALDI', '11 RUE HENRI BERALDI', 43.608605, 1.4436, 15),
  (10, '00010 - PLACE ESQUIROL', '15 PL ETIENNE ESQUIROL', 43.600348, 1.444659, 44),
  (31, '00031 - PLACE DU PEYROU', '7 RUE DES SALENQUES', 43.607369, 1.439453, 20),
  (30, 'PLACE ANATOLE FRANCE', '40 PL ANATOLE FRANCE', 43.606241, 1.438341, 25),
  (21, 'CARNOT - LABÉDA', '63 BD LAZARE CARNOT', 43.604079, 1.450158, 25),
  (288, 'METZ - MARCHANDS', '28 RUE DES MARCHANDS', 43.600021, 1.44293, 36),
  (56, 'SAINT-SERNIN - MERLY', '1 RUE MERLY', 43.609191, 1.442749, 15),
  (29, '00029 - VALADE', '31 RUE VALADE', 43.605031, 1.437386, 21),
  (55, 'ST-SERNIN - GATIEN-ARNOULT', '2 RUE GATIEN ARNOULT', 43.609022, 1.441105, 15),
  (25, '00025 - PLACE ROUAIX', '1 RUE DES TOURNEURS', 43.599525, 1.445544, 18),
  (54, 'CHAÎNE - TIERCERETTES', '10 RUE DE LA CHAINE', 43.608674, 1.439461, 17),
  (49, 'PLACE DU PONT-NEUF', 'DEVANT 12 PLACE DU PONT NEUF', 43.599598, 1.440942, 24),
  (34, 'STRASBOURG - BOSC', '15 RUE JOSEPH BOSC', 43.609766, 1.445681, 22),
  (35, "00035 - PLACE JEANNE D'ARC", '1 RUE RAYMOND IV', 43.609602, 1.446881, 25),
  (57, 'ARCOLE - MERLY', '15 RUE MERLY', 43.6103, 1.442975, 15),
  (22, '00022 - CARNOT - ROLAND', '24 BD LAZARE CARNOT', 43.602914, 1.451719, 20),
  (24, 'PLACE SAINT-ÉTIENNE', '14 PL SAINT-ETIENNE', 43.600055, 1.449273, 22),
  (38, '00038 - JAURÈS - BACHELIER', '54 ALLEE JEAN JAURES', 43.607222, 1.451244, 31),
  (28, '00028 - PLACE SAINT-PIERRE', '2 PLACE SAINT-PIERRE', 43.603228, 1.436034, 22),
  (99, '00099 - METZ - REMPART ST-ÉTIENNE', '7 RUE DU REMPART ST ETIENNE', 43.600825, 1.450655, 16),
  (27, '00027 - TOUNIS - PONT NEUF', '122 QUAI DE TOUNIS', 43.598966, 1.440387, 22),
  (58, '00058 - ARCOLE  - CONCORDE', '4 RUE DE LA CONCORDE', 43.610663, 1.443637, 25),
  (36, '00036 - PLACE ROBERT SCHUMAN', '5 PL ROBERT SCHUMAN', 43.609622, 1.449431, 19),
  (39, 'PLACE DE DAMLOUP', '9 PL DE DAMLOUP', 43.605855, 1.452805, 19),
  (53, '00053 - PLACE SAINT-JULIEN', 'PLACE SAINT JULIEN', 43.608639, 1.436965, 25),
  (26, 'DALBADE - PARADOUX', '9 RUE HENRY DE GORSSE', 43.597941, 1.443002, 22),
  (23, 'CARNOT - IDRAC', '6 BD LAZARE CARNOT', 43.601372, 1.452038, 26),
  (40, '00040 - COLOMBETTE - MAURY', '41 RUE DE LA COLOMBETTE', 43.604565, 1.453659, 16),
  (46, '00046 - PLACE DES CARMES', '1 PL DES CARMES', 43.597364, 1.445314, 20),
  (51, 'DUPORTAL - CANAL DE BRIENNE', '1 BD ARMAND DUPORTAL', 43.605342, 1.434081, 18),
  (91, '00091 - ARCOLE - BALANCE', "48 BD D'ARCOLE", 43.611556, 1.439662, 21),
  (41, '00041 - RIQUET - CAMICHEL', '1 RUE CHARLES CAMICHEL', 43.602708, 1.454367, 21),
  (52, '00052 - DUPORTAL - RAYMOND V', '39 BD ARMAND DUPORTAL', 43.608571, 1.434762, 21),
  (79, 'VIGUERIE -  LANGE', '1 PL LANGE', 43.601016, 1.434129, 20),
  (75, "CHÂTEAU D'EAU", '12 PLACE LAGANNE', 43.59859, 1.436594, 21),
  (90, 'LASCROSSES - ARNAUD BERNARD', '3B BD LASCROSSES', 43.611271, 1.438093, 25),
  (63, 'PISCINE LÉO LAGRANGE', '54 RUE DES SEPT TROUBADOURS', 43.607468, 1.454329, 22),
  (64, 'PÉRI - MERCADIER', '30 RUE GABRIEL PERI', 43.606208, 1.455005, 24),
  (62, 'JAURÈS - BONREPOS', '81 ALLEE JEAN JAURES', 43.609222, 1.453542, 24),
  (84, '00084 - BRIENNE - MANUFACTURE', '19T ALL DE BRIENNE', 43.605381, 1.432485, 24),
  (89, '00089 - COMPANS CAFFARELLI MÉTRO', '1 ESP COMPANS-CAFFARELLI', 43.611073, 1.436704, 22),
  (45, 'OZENNE - NAZARETH', '10 RUE THEODORE OZENNE', 43.596314, 1.447081, 19),
  (88, '00088 - LASCROSSES - DUPORTAL', '17T BD LASCROSSES', 43.61009, 1.434974, 25),
  (44, 'PLACE SAINT-JACQUES', '1 ALL FORAIN FRANCOIS VERDIER', 43.597825, 1.451609, 22),
  (60, '00060 - PLACE ROQUELAINE', '32 PL ROQUELAINE', 43.612615, 1.448286, 24),
  (92, '00092 - CHALETS - DOUVILLÉ', '31 RUE DES CHALETS', 43.613149, 1.441326, 15),
  (43, '00043 - PLACE DUPUY', '14 PL DOMINIQUE MARTIN DUPUY', 43.600188, 1.454764, 22),
  (61, '00061 - MATABIAU GARE - BONREPOS', '12 BD DE BONREPOS', 43.611052, 1.452593, 40),
  (59, '00059 - CONCORDE - PRINTEMPS', '61 RUE DE LA CONCORDE', 43.613442, 1.446395, 18),
  (121, 'SERRES - ARNAUD BERNARD', '33 AV HONORE SERRES', 43.612627, 1.438268, 17),
  (47, '00047 -  LANGUEDOC - NAZARETH', '12 RUE DU LANGUEDOC', 43.595247, 1.445416, 30),
  (42, '00042 - ESCANDE - DAURIAC', '3 BD PR LEOPOLD ESCANDE', 43.601607, 1.456158, 20),
  (76, '00076 - RECLUSANE - PLACE OLIVIER', '1 RUE RECLUSANE', 43.598478, 1.434043, 16),
  (66, 'JARDIN ROYAL', 'RUE DU 8 MAI 1945', 43.596419, 1.45104, 23),
  (74, '00074 - LAGANNE - TEINTURIERS', '37 RUE LAGANNE', 43.596667, 1.436229, 18),
  (97, '00097 - BONREPOS - RAYMOND IV', '66 RUE RAYMOND IV', 43.612475, 1.451558, 21),
  (96, 'MÉDIATHÈQUE JOSÉ CABANIS', '50 RUE DU GENERAL COMPANS', 43.609757, 1.455212, 25),
  (65, '00065 - VERDIER - GRAND ROND', '2 ALL FORAIN FRANCOIS VERDIER', 43.596904, 1.452596, 27),
  (87, 'LASCROSSES - LECLERC', '47 BD LASCROSSES', 43.609277, 1.432157, 25),
  (85, '00085 - BARCELONE - LECLERC', '2 BD DU MARECHAL LECLERC', 43.606847, 1.430615, 22),
  (48, 'PLACE DU SALIN', '18 PL DU SALIN', 43.594461, 1.443822, 32),
  (93, 'BD MATABIAU - INGRES', '57 RUE DU PRINTEMPS', 43.614574, 1.443571, 17),
  (50, '00050 - HAURIOU - GARONNETTE', '1 AV MAURICE HAURIOU', 43.594359, 1.44095, 23),
  (67, '00067 - GUESDE - OZENNE', '35 ALL JULES GUESDE', 43.594812, 1.449176, 22),
  (176, 'CIMETIÈRE - COMPANS', '1 RUE DU GENERAL COMPANS', 43.606701, 1.458143, 18),
  (196, 'PUJOL - GOUJON', '6 RUE JEAN GOUJON', 43.601719, 1.458019, 20),
  (334, 'GLOIRE - ST-BERTRAND', '1 RUE SAINT-BERTRAND', 43.605557, 1.458483, 13),
  (110, '00110 - SERRES - CABANEL', '16 RUE ALEXANDRE CABANEL', 43.614227, 1.437999, 18),
  (111, '00111 - BD DES MINIMES - PASSERELLE', '38B BD DES MINIMES', 43.615273, 1.442937, 27),
  (94, '00094 - LYON - SÉMARD', '76 BD DE LA GARE', 43.614083, 1.451158, 25),
  (107, '00107 - LASCROSSE - SÉBASTOPOL', '1 RUE DE SEBASTOPOL', 43.60962, 1.430401, 27),
  (78, '00078 - ST-CYPRIEN - MÉTRO DARRÉ', '14 PL INTERIEURE ST CYPRIEN', 43.598124, 1.431382, 17),
  (77, '00077 - ST-CYPRIEN - MÉTRO VIÉ', '2 PL INTERIEURE SAINT-CYPRIEN', 43.59778, 1.431619, 13),
  (149, '00149 - BD DES MINIMES - RAISIN', '2 CHEMIN DU RAISIN', 43.61539, 1.448573, 22),
  (5, '00005 - MARENGO - LEDUC', '5 RUE RENE LEDUC', 43.611386, 1.456729, 19),
  (81, '00081 - JARDIN RAYMOND VI', 'ALLEE CHARLES DE FITTE', 43.599797, 1.429521, 33),
  (100, '00100 - PORT ST-SAUVEUR - SABATIER', '16 ALL PAUL SABATIER', 43.596652, 1.45564, 20),
  (83, '00083 - SÉJOURNÉ - AMIDONNIERS', '2 AV PAUL SEJOURNE', 43.605687, 1.428225, 17),
  (82, '00082 - SÉJOURNÉ - PT DES CATALANS', '1 AV PAUL SEJOURNE', 43.605804, 1.428054, 21),
  (68, '00068 - PALAIS DE JUSTICE  MÉTRO', '1 BIS ALLEE JULES GUESDE', 43.592782, 1.444726, 16),
  (80, '00080 - FITTE - VARSI', '89B ALLEE CHARLES DE FITTE', 43.599637, 1.429338, 22),
  (86, '00086 - HÉRACLÈS - BÉARNAIS', '23 RUE DU BEARNAIS', 43.608004, 1.428585, 20),
  (73, 'FITTE - TEINTURIERS', '40 ALLEE CHARLES DE FITTE', 43.596294, 1.432158, 16),
  (69, 'FEUGA - PONT ST-MICHEL', '11 ALL PAUL FEUGA', 43.592388, 1.442463, 18),
  (15, '00015 - PORT ST-SAUVEUR - SEEL', '5 PORT SAINT-SAUVEUR', 43.596411, 1.456584, 20),
  (335, '00335 - COLONNE - REILLE', '5 RUE MARECHAL HONORE REILLE', 43.609218, 1.459543, 13),
  (72, 'FITTE -  MAGNÉ', '23 ALL CHARLES DE FITTE', 43.59522, 1.432503, 20),
  (109, '00109 - HÔTEL DE DÉPARTEMENT', '1 BD DE LA MARQUETTE', 43.615275, 1.434944, 25),
  (113, '00113 - DUMÉRIL - LAMARCK', '58 RUE DUMERIL', 43.592349, 1.449015, 20),
  (102, '00102 -  MISTRAL - FLEURANCE', '18 ALLEE FREDERIC MISTRAL', 43.593567, 1.453066, 19),
  (291, 'ÎLE DU RAMIER TRAMWAY', 'AVENUE DU GRAND RAMIER', 43.592077, 1.439829, 13),
  (71, '00071 - FER À CHEVAL - COURS DILLON', '3 RUE LAGANNE', 43.593227, 1.435062, 22),
  (105, 'BILLIÈRES - CHAMPÊTRE', '12 AV ETIENNE BILLIERES', 43.597539, 1.428891, 18),
  (195, 'RIEUX - CHANT DU MERLE', '15 RUE PIERRE LAROUSSE', 43.597355, 1.459063, 18),
  (123, '00123 - HOTEL DE POLICE', '1 RUE DE CHAUSSAS', 43.61497, 1.432909, 23),
  (148, 'COLLIGNON - RAISIN', '16 AV DE COLLIGNON', 43.617712, 1.445142, 19),
  (122, '00122 - PASSERELLE HAEDENS', '57 BD DE L EMBOUCHURE', 43.613504, 1.430339, 19),
  (108, 'MARQUETTE - SÉBASTOPOL', '40 RUE SEBASTOPOL', 43.612279, 1.428827, 20),
  (103, '00103 - ST-MICHEL - STE-CATHERINE', '134 GRANDE RUE SAINT-MICHEL', 43.590847, 1.445284, 20),
  (95, 'THÉÂTRE GARONNE', "4 AV DU CHÂTEAU D'EAU", 43.602426, 1.425347, 22),
  (70, '00070 - PLACE DU FER À CHEVAL', '5 PLACE DU FER A CHEVAL', 43.592366, 1.434121, 18),
  (339, 'GLOIRE - SAVIGNAC', '57 RUE LABAT DE SAVIGNAC', 43.605899, 1.463601, 13),
  (126, '00126 - BONNEFOY - ARAGO', '18 RUE BONNEFOY', 43.616939, 1.454243, 22),
  (115, 'DUMERIL - SAINT JOSEPH', '104 RUE ALFRED DUMERIL', 43.591224, 1.452159, 18),
  (154, '00154 - HÔTEL DE REGION', '4 RUE DES GALLOIS', 43.589928, 1.441706, 19),
  (124, 'ÉGLISE DES MINIMES', '27 AV DES MINIMES', 43.618287, 1.436857, 18),
  (37, '00037 - STE-LUCIE - ARCS ST-CYPRIEN', '53 RUE SAINTE-LUCIE', 43.593516, 1.430039, 18),
  (116, '00116 - ST-MICHEL - MAGENDIE', '88 GRANDE RUE SAINT-MICHEL', 43.589553, 1.445888, 15),
  (117, 'BILLIERES - ROGUET', '39 AVENUE ETIENNE BILLIERES', 43.596889, 1.426109, 20),
  (197, 'PUJOL - PÉRIGNON', '6 AV LOUIS BLERIOT', 43.600361, 1.464039, 20),
  (106, '00106 - BRIENNE - DELORME', '99 ALL DE BRIENNE', 43.608424, 1.423848, 21),
  (344, '00344 - RIEUX - VAISSE', '58 AVENUE JEAN RIEUX', 43.596256, 1.462071, 13),
  (114, 'MONTPLAISIR - DELIEUX', '43 RUE MONTPLAISIR', 43.592347, 1.457491, 20),
  (321, 'NÉGRENEYS - ANGES', '57 RUE DES ANGES', 43.620308, 1.440963, 13),
  (146, 'SANG DE SERP - DAGNAUX', '57 CHEMIN DU SANG DE SERP', 43.61567, 1.428308, 20),
  (251, 'JOLIMONT MÉTRO', '26 AV LEON BLUM', 43.61432, 1.461721, 13),
  (130, "00130 - PATTE D'OIE - MÉTRO", '66 TER AV ETIENNE BILLIERES', 43.596716, 1.424382, 15),
  (336, 'COLONNE - SALONIQUE', '90 AVENUE DE LA COLONNE', 43.610556, 1.464953, 13),
  (118, '00118 - PLACE DU BUSCA', 'PLACE DU BUSCA', 43.588588, 1.451003, 16),
  (145, 'GOUNOD - GARROS', '29 RUE ROLAND GARROS', 43.613881, 1.424953, 20),
  (290, '00290 - AMIDONNIERS - DEBAT-PONSAN', '71 BIS RUE DES AMIDONNIERS', 43.606453, 1.420798, 13),
  (127, '00127 - DEMOISELLES - BÉGUÉ-DAVID', '1 RUE BEGUE', 43.589802, 1.455967, 15),
  (134, 'EGLISE BONNEFOY', "8 ALLEE DE L'EGLISE BONNEFOY", 43.619031, 1.456759, 19),
  (133, 'MINIMES  C.NOUGARO MÉTRO', '71 AV DES MINIMES', 43.620693, 1.435612, 22),
  (292, 'ÎLE DU RAMIER - PASSERELLE POUJADE', 'ALLEE DU PROFESSEUR CAMILLE SOULA', 43.588124, 1.436312, 13),
  (213, 'PUJOL - CHAUBET', '129 AV DE CASTRES', 43.600704, 1.467249, 17),
  (246, 'WAGNER - BRUNHES', '29 BD RICHARD WAGNER', 43.603842, 1.420002, 20),
  (137, 'BRUNHES - FONTAINES', '68 BD JEAN BRUNHES', 43.600473, 1.420165, 15),
  (104, '00104 - AV. DE MURET TRAMWAY', '219 AV DE MURET', 43.589126, 1.431449, 18),
  (286, '00286 - FONTAINES - BRUN', '40 RUE DES FONTAINES', 43.600241, 1.42564, 13),
];
