import 'package:flutter_test/flutter_test.dart';
import 'package:wikitree_viewer/util/names.dart';

void main() {
  test('folds the accents a surname can wear', () {
    // WikiTree matches "Kordic" to "Kordić", so the app has to agree with it about
    // accents while it disagrees about hyphens.
    expect(foldName('Kordić'), 'kordic');
    expect(foldName('Karađorđević'), 'karadordevic');
    expect(foldName('Bolívar'), 'bolivar');
    expect(foldName('Bragança'), 'braganca');
    expect(foldName('Müller'), 'muller');
    expect(foldName('Šenoa'), 'senoa');
    expect(foldName('Strauß'), 'strauss');
  });

  test('treats the underscore WikiTree uses as a space', () {
    expect(foldName('Van_Beethoven'), 'van beethoven');
    expect(foldName('Van Beethoven'), 'van beethoven');
    expect(foldName('  Van__Beethoven  '), 'van beethoven');
  });

  test('keeps a compound surname apart from either half', () {
    expect(foldName('Nakarada-Kordic'), 'nakarada-kordic');
    expect(foldName('Nakarada-Kordic'), isNot(foldName('Nakarada')));
    expect(foldName('Nakarada-Kordic'), isNot(foldName('Kordic')));
  });
}
