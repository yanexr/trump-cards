import 'package:intl/intl.dart';

class Unit {
  const Unit(this.symbol, this.name, this.factor, [this.offset = 0]);

  final String symbol;
  final String name;
  final double factor;
  final double offset;

  double fromBase(double base) => base * factor + offset;
  double toBase(double shown) => (shown - offset) / factor;
}

class Measure {
  const Measure(this.key, this.units);

  final String key;
  final List<Unit> units;

  String get settingsKey => '${key}Unit';
}

/// Card values are always stored in the first unit of their measure. The order
/// of the units is persisted by index in the settings, so only append to it.
const measures = <String, Measure>{
  'power': Measure('power', [Unit('kW', 'kilowatt', 1), Unit('W', 'watt', 1000), Unit('hp', 'horsepower', 1.34102)]),
  'force': Measure('force', [
    Unit('kN', 'kilonewton', 1),
    Unit('N', 'newton', 1000),
    Unit('lbf', 'poundForce', 224.809),
  ]),
  'velocity': Measure('velocity', [
    Unit('km/h', 'kilometrePerHour', 1),
    Unit('m/s', 'metrePerSecond', 1 / 3.6),
    Unit('mph', 'milePerHour', 0.621371),
    Unit('ft/s', 'footPerSecond', 0.911344),
    Unit('kn', 'knot', 0.539957),
    Unit('Ma', 'mach', 0.00081),
  ]),
  'mass': Measure('mass', [
    Unit('kg', 'kilogram', 1),
    Unit('lb', 'pound', 2.20462),
    Unit('M☉', 'solarMass', 5.02785e-31),
  ]),
  'clockTime': Measure('clockTime', [
    Unit('s', 'second', 1),
    Unit('min', 'minute', 1 / 60),
    Unit('h', 'hour', 1 / 3600),
  ]),
  'calendarTime': Measure('calendarTime', [Unit('y', 'year', 1), Unit('mo', 'month', 12), Unit('d', 'day', 365)]),
  'currency': Measure('currency', [
    Unit('€', 'euro', 1),
    Unit(r'$', 'usDollar', 1.09),
    Unit('£', 'poundSterling', 0.86),
    Unit(r'R$', 'brazilianReal', 5.4),
    Unit('¥', 'yen', 159),
    Unit('₹', 'rupee', 90.5),
    Unit(r'A$', 'australianDollar', 1.69),
    Unit(r'C$', 'canadianDollar', 1.47),
    Unit('CN¥', 'yuan', 7.94),
    Unit('R', 'rand', 20.84),
    Unit('CHF', 'swissFranc', 0.96),
  ]),
  'dimension': Measure('dimension', [
    Unit('m', 'metre', 1),
    Unit('ft', 'foot', 3.28084),
    Unit('AU', 'astronomicalUnit', 6.68459e-12),
    Unit('ly', 'lightYear', 1.057e-16),
  ]),
  'count': Measure('count', [Unit('', 'none', 1)]),
  'density': Measure('density', [
    Unit('/km²', 'perSquareKilometre', 1),
    Unit('/mi²', 'perSquareMile', 2.58999),
    Unit('/ha', 'perHectare', 0.01),
  ]),
  'percentage': Measure('percentage', [Unit('%', 'percent', 1), Unit('‰', 'permille', 10)]),
  'temperature': Measure('temperature', [
    Unit('°C', 'celsius', 1),
    Unit('°F', 'fahrenheit', 1.8, 32),
    Unit('K', 'kelvin', 1, 273.15),
  ]),
  'volume': Measure('volume', [
    Unit('m³', 'cubicMetre', 1),
    Unit('ft³', 'cubicFoot', 35.3147),
    Unit('gal', 'gallon', 264.172),
    Unit('l', 'litre', 1000),
  ]),
  'longDistance': Measure('longDistance', [
    Unit('ly', 'lightYear', 1),
    Unit('AU', 'astronomicalUnit', 63241.077),
    Unit('m', 'metre', 9.46073e15),
    Unit('ft', 'foot', 3.10391e16),
  ]),
  'highMass': Measure('highMass', [
    Unit('M☉', 'solarMass', 1),
    Unit('kg', 'kilogram', 1.98847e30),
    Unit('lb', 'pound', 4.38382e30),
  ]),
};

Measure measureOf(String key) => measures[key] ?? measures['count']!;

String formatNumber(double value, String locale) {
  final abs = value.abs();
  if (abs == 0) return '0';
  final String pattern;
  if (abs >= 1e15 || abs < 0.001) {
    return NumberFormat.scientificPattern(locale).format(value);
  } else if (abs >= 1e6) {
    return NumberFormat.compact(locale: locale).format(value);
  } else if (abs >= 100) {
    pattern = '#,##0';
  } else if (abs >= 10) {
    pattern = '#,##0.#';
  } else if (abs >= 1) {
    pattern = '#,##0.##';
  } else {
    pattern = '0.####';
  }
  return NumberFormat(pattern, locale).format(value);
}
