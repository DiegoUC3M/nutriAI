const _accentedLetters = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

final _accents = RegExp('[áéíóúüñ]');
final _combiningMarks = RegExp(r'[\u0300-\u036f]');

String normalizeFoodSearch(String text) => text
    .toLowerCase()
    .replaceAll(_combiningMarks, '')
    .replaceAllMapped(_accents, (match) => _accentedLetters[match[0]]!);
