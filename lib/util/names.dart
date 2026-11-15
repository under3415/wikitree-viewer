/// Comparing surnames the way a reader means them.
///
/// WikiTree's search is forgiving in both directions: it matches `Kordic` to
/// `Kordić`, and it treats a compound surname as a match for either half -
/// `Nakarada` finds `Nakarada-Kordic`, which is a different family name and not
/// what "match surname exactly" promises. No API parameter turns that off
/// (measured: `skipVariants`, `lastNameMatch=strict` and `=birth` all still
/// return the compound names), so the app compares the surnames itself, and it has
/// to agree with WikiTree about accents while disagreeing about hyphens.
library;

/// Accented and special letters folded to the plain ones they are typed as.
///
/// Only Latin: every language the app speaks writes its surnames with these, and
/// a Serbian reader typing `Karadjordjevic` should find `Karađorđević`.
const Map<String, String> _folded = <String, String>{
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ă': 'a',
  'ą': 'a',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'ĉ': 'c',
  'ċ': 'c',
  'ď': 'd',
  'đ': 'd',
  'ð': 'd',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ĕ': 'e',
  'ė': 'e',
  'ę': 'e',
  'ě': 'e',
  'ğ': 'g',
  'ģ': 'g',
  'ġ': 'g',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ĭ': 'i',
  'į': 'i',
  'ı': 'i',
  'ĺ': 'l',
  'ļ': 'l',
  'ľ': 'l',
  'ł': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ņ': 'n',
  'ň': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ŏ': 'o',
  'ő': 'o',
  'ŕ': 'r',
  'ŗ': 'r',
  'ř': 'r',
  'ś': 's',
  'ŝ': 's',
  'ş': 's',
  'š': 's',
  'ș': 's',
  'ß': 'ss',
  'ť': 't',
  'ţ': 't',
  'ț': 't',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ŭ': 'u',
  'ů': 'u',
  'ű': 'u',
  'ų': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ŷ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
};

/// A surname reduced to something comparable: no case, no accents, no
/// underscores standing in for spaces, and single spaces between the words.
String foldName(String value) {
  final buffer = StringBuffer();
  var lastWasSpace = true;
  for (final rune in value.toLowerCase().runes) {
    final character = String.fromCharCode(rune);
    final folded = _folded[character] ?? character;
    // WikiTree writes surnames with spaces as underscores: `Van_Beethoven`.
    final isSpace = folded == '_' || folded == ' ';
    if (isSpace) {
      if (!lastWasSpace) buffer.write(' ');
      lastWasSpace = true;
      continue;
    }
    buffer.write(folded);
    lastWasSpace = false;
  }
  return buffer.toString().trim();
}
