class CountryCode {
  const CountryCode({
    required this.iso,
    required this.name,
    required this.dialCode,
  });

  final String iso;
  final String name;
  final String dialCode;

  String get dialDigits => dialCode.startsWith('+') ? dialCode.substring(1) : dialCode;

  String get flagEmoji => countryFlagEmoji(iso);

  String get semanticsLabel => 'Country code, $name plus $dialDigits';
}

String countryFlagEmoji(String isoCode) {
  final upper = isoCode.trim().toUpperCase();
  if (upper.length != 2) return '🏳️';
  final first = upper.codeUnitAt(0);
  final second = upper.codeUnitAt(1);
  if (first < 65 || first > 90 || second < 65 || second > 90) return '🏳️';
  return String.fromCharCodes([0x1F1E6 + (first - 65), 0x1F1E6 + (second - 65)]);
}

const List<CountryCode> countriesPart1 = [
  CountryCode(iso: 'AF', name: 'Afghanistan', dialCode: '+93'),
  CountryCode(iso: 'AL', name: 'Albania', dialCode: '+355'),
  CountryCode(iso: 'DZ', name: 'Algeria', dialCode: '+213'),
  CountryCode(iso: 'AD', name: 'Andorra', dialCode: '+376'),
  CountryCode(iso: 'AO', name: 'Angola', dialCode: '+244'),
  CountryCode(iso: 'AG', name: 'Antigua and Barbuda', dialCode: '+1'),
  CountryCode(iso: 'AR', name: 'Argentina', dialCode: '+54'),
  CountryCode(iso: 'AM', name: 'Armenia', dialCode: '+374'),
  CountryCode(iso: 'AU', name: 'Australia', dialCode: '+61'),
  CountryCode(iso: 'AT', name: 'Austria', dialCode: '+43'),
  CountryCode(iso: 'AZ', name: 'Azerbaijan', dialCode: '+994'),
  CountryCode(iso: 'BS', name: 'Bahamas', dialCode: '+1'),
  CountryCode(iso: 'BH', name: 'Bahrain', dialCode: '+973'),
  CountryCode(iso: 'BD', name: 'Bangladesh', dialCode: '+880'),
  CountryCode(iso: 'BB', name: 'Barbados', dialCode: '+1'),
  CountryCode(iso: 'BY', name: 'Belarus', dialCode: '+375'),
  CountryCode(iso: 'BE', name: 'Belgium', dialCode: '+32'),
  CountryCode(iso: 'BZ', name: 'Belize', dialCode: '+501'),
  CountryCode(iso: 'BJ', name: 'Benin', dialCode: '+229'),
  CountryCode(iso: 'BT', name: 'Bhutan', dialCode: '+975'),
  CountryCode(iso: 'BO', name: 'Bolivia', dialCode: '+591'),
  CountryCode(iso: 'BA', name: 'Bosnia and Herzegovina', dialCode: '+387'),
  CountryCode(iso: 'BW', name: 'Botswana', dialCode: '+267'),
  CountryCode(iso: 'BR', name: 'Brazil', dialCode: '+55'),
  CountryCode(iso: 'BN', name: 'Brunei', dialCode: '+673'),
  CountryCode(iso: 'BG', name: 'Bulgaria', dialCode: '+359'),
  CountryCode(iso: 'BF', name: 'Burkina Faso', dialCode: '+226'),
  CountryCode(iso: 'BI', name: 'Burundi', dialCode: '+257'),
  CountryCode(iso: 'CV', name: 'Cabo Verde', dialCode: '+238'),
  CountryCode(iso: 'KH', name: 'Cambodia', dialCode: '+855'),
  CountryCode(iso: 'CM', name: 'Cameroon', dialCode: '+237'),
  CountryCode(iso: 'CA', name: 'Canada', dialCode: '+1'),
  CountryCode(iso: 'CF', name: 'Central African Republic', dialCode: '+236'),
  CountryCode(iso: 'TD', name: 'Chad', dialCode: '+235'),
  CountryCode(iso: 'CL', name: 'Chile', dialCode: '+56'),
  CountryCode(iso: 'CN', name: 'China', dialCode: '+86'),
  CountryCode(iso: 'CO', name: 'Colombia', dialCode: '+57'),
  CountryCode(iso: 'KM', name: 'Comoros', dialCode: '+269'),
  CountryCode(iso: 'CG', name: 'Congo', dialCode: '+242'),
  CountryCode(iso: 'CD', name: 'Congo (DRC)', dialCode: '+243'),
  CountryCode(iso: 'CR', name: 'Costa Rica', dialCode: '+506'),
  CountryCode(iso: 'CI', name: "Cote d'Ivoire", dialCode: '+225'),
  CountryCode(iso: 'HR', name: 'Croatia', dialCode: '+385'),
  CountryCode(iso: 'CU', name: 'Cuba', dialCode: '+53'),
  CountryCode(iso: 'CY', name: 'Cyprus', dialCode: '+357'),
  CountryCode(iso: 'CZ', name: 'Czechia', dialCode: '+420'),
  CountryCode(iso: 'DK', name: 'Denmark', dialCode: '+45'),
  CountryCode(iso: 'DJ', name: 'Djibouti', dialCode: '+253'),
  CountryCode(iso: 'DM', name: 'Dominica', dialCode: '+1'),
  CountryCode(iso: 'DO', name: 'Dominican Republic', dialCode: '+1'),
  CountryCode(iso: 'EC', name: 'Ecuador', dialCode: '+593'),
  CountryCode(iso: 'EG', name: 'Egypt', dialCode: '+20'),
  CountryCode(iso: 'SV', name: 'El Salvador', dialCode: '+503'),
  CountryCode(iso: 'GQ', name: 'Equatorial Guinea', dialCode: '+240'),
  CountryCode(iso: 'ER', name: 'Eritrea', dialCode: '+291'),
  CountryCode(iso: 'EE', name: 'Estonia', dialCode: '+372'),
  CountryCode(iso: 'SZ', name: 'Eswatini', dialCode: '+268'),
  CountryCode(iso: 'ET', name: 'Ethiopia', dialCode: '+251'),
  CountryCode(iso: 'FJ', name: 'Fiji', dialCode: '+679'),
  CountryCode(iso: 'FI', name: 'Finland', dialCode: '+358'),
  CountryCode(iso: 'FR', name: 'France', dialCode: '+33'),
  CountryCode(iso: 'GA', name: 'Gabon', dialCode: '+241'),
  CountryCode(iso: 'GM', name: 'Gambia', dialCode: '+220'),
  CountryCode(iso: 'GE', name: 'Georgia', dialCode: '+995'),
  CountryCode(iso: 'DE', name: 'Germany', dialCode: '+49'),
  CountryCode(iso: 'GH', name: 'Ghana', dialCode: '+233'),
  CountryCode(iso: 'GR', name: 'Greece', dialCode: '+30'),
  CountryCode(iso: 'GD', name: 'Grenada', dialCode: '+1'),
  CountryCode(iso: 'GT', name: 'Guatemala', dialCode: '+502'),
  CountryCode(iso: 'GN', name: 'Guinea', dialCode: '+224'),
  CountryCode(iso: 'GW', name: 'Guinea-Bissau', dialCode: '+245'),
  CountryCode(iso: 'GY', name: 'Guyana', dialCode: '+592'),
  CountryCode(iso: 'HT', name: 'Haiti', dialCode: '+509'),
  CountryCode(iso: 'HN', name: 'Honduras', dialCode: '+504'),
  CountryCode(iso: 'HK', name: 'Hong Kong', dialCode: '+852'),
  CountryCode(iso: 'HU', name: 'Hungary', dialCode: '+36'),
  CountryCode(iso: 'IS', name: 'Iceland', dialCode: '+354'),
  CountryCode(iso: 'IN', name: 'India', dialCode: '+91'),
  CountryCode(iso: 'ID', name: 'Indonesia', dialCode: '+62'),
  CountryCode(iso: 'IR', name: 'Iran', dialCode: '+98'),
  CountryCode(iso: 'IQ', name: 'Iraq', dialCode: '+964'),
  CountryCode(iso: 'IE', name: 'Ireland', dialCode: '+353'),
  CountryCode(iso: 'IL', name: 'Israel', dialCode: '+972'),
  CountryCode(iso: 'IT', name: 'Italy', dialCode: '+39'),
  CountryCode(iso: 'JM', name: 'Jamaica', dialCode: '+1'),
  CountryCode(iso: 'JP', name: 'Japan', dialCode: '+81'),
  CountryCode(iso: 'JO', name: 'Jordan', dialCode: '+962'),
  CountryCode(iso: 'KZ', name: 'Kazakhstan', dialCode: '+7'),
  CountryCode(iso: 'KE', name: 'Kenya', dialCode: '+254'),
  CountryCode(iso: 'KI', name: 'Kiribati', dialCode: '+686'),
  CountryCode(iso: 'KP', name: 'Korea (North)', dialCode: '+850'),
  CountryCode(iso: 'KR', name: 'Korea (South)', dialCode: '+82'),
  CountryCode(iso: 'KW', name: 'Kuwait', dialCode: '+965'),
  CountryCode(iso: 'KG', name: 'Kyrgyzstan', dialCode: '+996'),
  CountryCode(iso: 'LA', name: 'Laos', dialCode: '+856'),
  CountryCode(iso: 'LV', name: 'Latvia', dialCode: '+371'),
  CountryCode(iso: 'LB', name: 'Lebanon', dialCode: '+961'),
  CountryCode(iso: 'LS', name: 'Lesotho', dialCode: '+266'),
  CountryCode(iso: 'LR', name: 'Liberia', dialCode: '+231'),
  CountryCode(iso: 'LY', name: 'Libya', dialCode: '+218'),
  CountryCode(iso: 'LI', name: 'Liechtenstein', dialCode: '+423'),
  CountryCode(iso: 'LT', name: 'Lithuania', dialCode: '+370'),
  CountryCode(iso: 'LU', name: 'Luxembourg', dialCode: '+352'),
];
