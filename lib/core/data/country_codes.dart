import 'dart:ui';

import 'countries_part2.dart';
import 'country_code.dart';

export 'country_code.dart';

const CountryCode defaultFallbackCountry = CountryCode(
  iso: 'IN',
  name: 'India',
  dialCode: '+91',
);

final List<CountryCode> allCountries = List<CountryCode>.unmodifiable([
  ...countriesPart1,
  ...countriesPart2,
]);

CountryCode countryByIso(String? iso) {
  final target = iso?.trim().toUpperCase();
  if (target == null || target.isEmpty) return defaultFallbackCountry;
  for (final country in allCountries) {
    if (country.iso == target) return country;
  }
  return defaultFallbackCountry;
}

CountryCode detectDefaultCountry([Locale? locale]) {
  final region = (locale ?? PlatformDispatcher.instance.locale).countryCode;
  if (region == null || region.trim().isEmpty) return defaultFallbackCountry;
  return countryByIso(region);
}

CountryCode? countryByDialCode(String dialCode) {
  final normalized = dialCode.startsWith('+') ? dialCode : '+$dialCode';
  for (final country in allCountries) {
    if (country.dialCode == normalized) return country;
  }
  return null;
}

List<CountryCode> filterCountries(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return allCountries;
  final qDigits = q.replaceAll('+', '');
  return allCountries.where((c) {
    return c.name.toLowerCase().contains(q) ||
        c.iso.toLowerCase().contains(q) ||
        c.dialCode.contains(q) ||
        (qDigits.isNotEmpty && c.dialDigits.contains(qDigits));
  }).toList();
}
