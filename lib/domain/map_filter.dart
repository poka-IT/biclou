import '../data/stations/station.dart';

/// What the map pins count, and which stations serve that need now.
enum MapFilter {
  bikes,
  electric,
  docks,
  terminal;

  int countFor(Station s) => switch (this) {
    MapFilter.bikes || MapFilter.terminal => s.bikes,
    MapFilter.electric => s.electrical,
    MapFilter.docks => s.stands,
  };

  bool shows(Station s) => this != MapFilter.terminal || s.paymentTerminal;

  /// Every bike the pin counts is electric: the pin takes the electric
  /// colour, whatever the filter.
  bool electricOnly(Station s) =>
      this != MapFilter.docks && countFor(s) > 0 && countFor(s) == s.electrical;

  /// Whether the station is useful for this filter right now.
  bool usable(Station s) => switch (this) {
    MapFilter.docks => s.canReturn && s.stands > 0,
    _ => s.canRent && countFor(s) > 0,
  };
}
