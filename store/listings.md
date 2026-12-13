# Store listing text

Google Play `Store listing` copy for the languages the app ships. Play's limits:
**title 30 characters**, **short description 80**, **full description 4000**.
Paste each block into Play Console → *Grow → Store listing → Manage translations →
Add language*, picking the matching locale.

Titles say *unofficial* in the reader's own language: WikiTree's name and logo are
theirs, and a listing that looks official invites both confusion and a takedown
request. If you would rather keep the brackets off, use plain `WikiTree Viewer`
(16 characters) and rely on the first line of the full description.

Locales match the app's six languages: `en-US`, `de-DE`, `es-ES`, `pt-BR`,
`fr-FR`, `sr` (Play's own entry for Serbian - the picker has no `sr-RS`, and the
script is not part of the tag; the app declares `sr-Latn` on Android and iOS). If
you prefer European Portuguese, change "compartilhar"/"aparelho" to
"partilhar"/"telemóvel" and name the locale `pt-PT`.

**Play does not learn any of this from the bundle.** An app bundle carries code
and in-app strings; the store listing is separate text that only exists in the
console. A new language therefore needs two independent steps, and the second one
is easy to forget:

1. *App*: `lib/l10n/app_<code>.arb`, `supportedLocales`, `locales_config.xml`
   (Android) and `CFBundleLocalizations` (iOS) - see README, *Languages*. Without
   the two platform files the app is translated but the bundle still looks
   English-only, which is what the Play listing shows.
2. *Listing*: Play Console → *Store listing → Manage translations → Select
   languages* → tick the language → *Apply*, then paste the block below into the
   three fields that appeared. Selecting languages only creates empty fields; the
   listing stays English until they are filled in and the release is published.

---

## English (en-US)

**Title** (28/30)

```
WikiTree Viewer (unofficial)
```

**Short description** (71/80)

```
WikiTree Viewer: explore and share your or famous people's family trees
```

**Full description**

```
WikiTree Viewer is an unofficial, read-only viewer for family trees published on
WikiTree. It is not affiliated with WikiTree.com, and all family data comes from
WikiTree's public API under their terms.

WHY WIKITREE IS WORTH YOUR TIME
WikiTree is a global, community-built family tree that is open to everyone and
free to use - no subscription, no paywall. That matters more than it sounds: a
tree you can read today will still be readable to your grandchildren, instead of
living behind a subscription that ends the day the payments stop. Nothing you
recorded disappears because a bill went unpaid.

LOOK UP PEOPLE WHO ARE ALREADY THERE
Type a WikiTree ID or paste a profile link. Try Windsor-1 or Kennedy-96 to see
how it works: the app draws the family around that person as an hourglass tree,
with ancestors above, descendants below, and photos, dates and places on every
card.

SEE YOUR OWN TREE
Build your own tree on WikiTree.com first - it is free - then open it here to walk
through it, and send it to family and friends as a link they can tap.

MADE FOR READING
- drag to pan, pinch to zoom, tap anyone to make them the middle of the tree
- back and close, so exploring never loses your place
- long-press for details and a link to the full profile on WikiTree
- English, German, Spanish, Portuguese, French and Serbian

WHAT IT DOES NOT DO
- no account, no sign-in, no ads, no analytics, no tracking
- read-only: nothing is edited or uploaded, and no profile data is stored on your
  device
- only anonymous crash reports, so that a broken screen can be fixed

WikiTree Viewer is a reading companion for WikiTree, not a copy of it: the tree you
visit here is the same one the community curates there.
```

---

## German (de-DE)

**Title** (29/30)

```
WikiTree Viewer (inoffiziell)
```

**Short description** (68/80)

```
WikiTree Viewer: eigene oder berühmte Stammbäume ansehen und teilen.
```

**Full description**

```
WikiTree Viewer ist ein inoffizieller Betrachter für Familienstammbäume auf
WikiTree - nur zum Lesen. Die App gehört nicht zu WikiTree.com; alle Familiendaten
kommen über die öffentliche WikiTree-API und bleiben den Bedingungen von WikiTree
unterworfen.

WARUM SICH WIKITREE LOHNT
WikiTree ist ein weltweites, offenes Stammbaumprojekt der Community: kostenlos,
ohne Abonnement, ohne Bezahlschranke. Das ist mehr, als es klingt. Ein Stammbaum,
den Sie heute lesen können, ist auch für Ihre Enkel noch lesbar - und nicht hinter
einem Abo eingesperrt, das endet, sobald Sie nicht mehr zahlen. Nichts, was Sie
eingetragen haben, verschwindet, weil eine Rechnung offen blieb.

MENSCHEN NACHSEHEN, DIE SCHON DA SIND
Geben Sie eine WikiTree-ID ein oder fügen Sie einen Profillink ein. Probieren Sie
Goethe-22 oder Van_Beethoven-1: Die App zeichnet die Familie um diese Person als
Sanduhr-Stammbaum - Vorfahren oben, Nachkommen unten -, mit Fotos, Daten und Orten
auf jeder Karte.

EIGENEN STAMMBAUM ANSEHEN
Legen Sie Ihren Stammbaum zuerst auf WikiTree.com an - kostenlos -, öffnen Sie ihn
dann hier, um ihn durchzugehen, und schicken Sie ihn als Link an Familie und
Freunde.

ZUM LESEN GEMACHT
- ziehen zum Verschieben, mit zwei Fingern zoomen, tippen macht eine Person zur
  Mitte des Baums
- Zurück und Schließen, damit Sie beim Erkunden nie die Stelle verlieren
- lange tippen für Details und den Link zum vollständigen Profil auf WikiTree
- Englisch, Deutsch, Spanisch, Portugiesisch, Französisch und Serbisch

WAS DIE APP NICHT MACHT
- kein Konto, keine Anmeldung, keine Werbung, keine Analyse, kein Tracking
- nur lesen: nichts wird bearbeitet oder hochgeladen, keine Profildaten werden auf
  dem Gerät gespeichert
- nur anonyme Absturzberichte, damit ein Fehler behoben werden kann

WikiTree Viewer ist eine Lesehilfe für WikiTree, keine Kopie: Der Baum, den Sie hier
sehen, ist derselbe, den die Community dort pflegt.
```

---

## Spanish (es-ES)

**Title** (28/30)

```
WikiTree Viewer (no oficial)
```

**Short description** (72/80)

```
WikiTree Viewer: explora y comparte árboles familiares, tuyos o famosos.
```

**Full description**

```
WikiTree Viewer es un visor no oficial, solo de lectura, para árboles familiares
publicados en WikiTree. No está afiliado a WikiTree.com: todos los datos familiares
llegan por la API pública de WikiTree y siguen sujetos a sus condiciones.

POR QUÉ MERECE LA PENA WIKITREE
WikiTree es un árbol familiar mundial, abierto y construido por la comunidad: es
gratis y no tiene suscripción ni muro de pago. Eso importa más de lo que parece: un
árbol que puedes leer hoy seguirá siendo legible para tus nietos, en lugar de vivir
detrás de una suscripción que termina el día que dejas de pagar. Nada de lo que
registraste desaparece porque una factura quedara sin pagar.

BUSCAR PERSONAS QUE YA ESTÁN
Escribe un identificador de WikiTree o pega el enlace de un perfil. Prueba con
Borges-69 o Bolívar-11: la app dibuja la familia alrededor de esa persona como un
árbol de reloj de arena, con los antepasados arriba, los descendientes abajo y
fotos, fechas y lugares en cada tarjeta.

VER TU PROPIO ÁRBOL
Crea tu árbol en WikiTree.com - es gratis -, ábrelo aquí para recorrerlo y mándalo a
tu familia y a tus amigos con un enlace que pueden tocar.

HECHO PARA LEER
- arrastra para mover, pellizca para ampliar, toca a alguien para ponerlo en el
  centro del árbol
- botones de atrás y cerrar, para no perder nunca el sitio mientras exploras
- mantén pulsado para ver los detalles y el enlace al perfil completo en WikiTree
- inglés, alemán, español, portugués y francés

LO QUE NO HACE
- sin cuenta, sin inicio de sesión, sin anuncios, sin analítica, sin rastreo
- solo lectura: nada se edita ni se sube, y no se guardan datos de perfiles en el
  dispositivo
- solo informes de fallos anónimos, para poder corregir un error

WikiTree Viewer es una ayuda para leer WikiTree, no una copia: el árbol que ves aquí
es el mismo que cuida la comunidad allí.
```

---

## Portuguese (pt-BR)

**Title** (29/30)

```
WikiTree Viewer (não oficial)
```

**Short description** (76/80)

```
WikiTree Viewer: explore e compartilhe árvores da sua família ou de famosos.
```

**Full description**

```
WikiTree Viewer é um visualizador não oficial, somente leitura, para árvores
genealógicas publicadas no WikiTree. Não é afiliado ao WikiTree.com: todos os dados
de família vêm da API pública do WikiTree e continuam sujeitos aos termos deles.

POR QUE O WIKITREE VALE A PENA
O WikiTree é uma árvore genealógica mundial, aberta e construída pela comunidade:
gratuita, sem assinatura e sem paywall. Isso vale mais do que parece: uma árvore que
você pode ler hoje continuará legível para os seus netos, em vez de ficar atrás de
uma assinatura que acaba no dia em que você deixa de pagar. Nada do que você
registrou desaparece porque uma fatura ficou em aberto.

ENCONTRE QUEM JÁ ESTÁ LÁ
Digite um ID do WikiTree ou cole o link de um perfil. Experimente Senna_da_Silva-1 ou
Bragança-8: o app desenha a família em volta dessa pessoa como uma árvore ampulheta,
com ancestrais acima, descendentes abaixo e fotos, datas e lugares em cada cartão.

VEJA SUA PRÓPRIA ÁRVORE
Crie a sua árvore no WikiTree.com - é gratuito -, abra aqui para percorrê-la e envie
para a família e os amigos com um link que eles podem tocar.

FEITO PARA LER
- arraste para mover, belisque para ampliar, toque em alguém para colocá-lo no centro
  da árvore
- botões de voltar e fechar, para nunca perder o lugar enquanto explora
- toque e segure para ver detalhes e o link do perfil completo no WikiTree
- inglês, alemão, espanhol, português, francês e sérvio

O QUE ELE NÃO FAZ
- sem conta, sem login, sem anúncios, sem análise, sem rastreamento
- somente leitura: nada é editado ou enviado, e nenhum dado de perfil é guardado no
  aparelho
- apenas relatórios de falha anônimos, para que um defeito possa ser corrigido

WikiTree Viewer é um companheiro de leitura do WikiTree, não uma cópia: a árvore que
você vê aqui é a mesma que a comunidade mantém lá.
```

---

## French (fr-FR)

**Title** (30/30 - right at the limit; plain `WikiTree Viewer` if Play complains)

```
WikiTree Viewer (non officiel)
```

**Short description** (79/80)

```
WikiTree Viewer : explorez et partagez des arbres, les vôtres ou de célébrités.
```

**Full description**

```
WikiTree Viewer est une visionneuse non officielle, en lecture seule, pour les
arbres généalogiques publiés sur WikiTree. Elle n'est pas affiliée à WikiTree.com :
toutes les données familiales viennent de l'API publique de WikiTree et restent
soumises à ses conditions.

POURQUOI WIKITREE VAUT LE DÉTOUR
WikiTree est un arbre généalogique mondial, ouvert et construit par la communauté :
gratuit, sans abonnement, sans paywall. Cela compte plus qu'il n'y paraît : un arbre
lisible aujourd'hui le restera pour vos petits-enfants, au lieu d'être enfermé
derrière un abonnement qui s'arrête le jour où vous cessez de payer. Rien de ce que
vous avez saisi ne disparaît parce qu'une facture est restée impayée.

RETROUVER DES PERSONNES DÉJÀ PRÉSENTES
Saisissez un identifiant WikiTree ou collez le lien d'un profil. Essayez Hugo-215
ou Bonaparte-1 : l'application dessine la famille autour de cette personne comme un
arbre en sablier, ancêtres en haut, descendants en bas, avec photos, dates et lieux
sur chaque carte.

VOIR VOTRE PROPRE ARBRE
Créez votre arbre sur WikiTree.com - c'est gratuit -, ouvrez-le ici pour le parcourir
et envoyez-le à votre famille et à vos amis sous forme de lien à toucher.

CONÇUE POUR LIRE
- faites glisser pour déplacer, pincez pour zoomer, touchez quelqu'un pour le placer
  au centre de l'arbre
- boutons retour et fermer, pour ne jamais perdre votre place en explorant
- appui long pour les détails et le lien vers le profil complet sur WikiTree
- anglais, allemand, espagnol, portugais, français et serbe

CE QU'ELLE NE FAIT PAS
- pas de compte, pas de connexion, pas de publicité, pas de mesure d'audience, pas de
  pistage
- lecture seule : rien n'est modifié ni envoyé, et aucune donnée de profil n'est
  enregistrée sur l'appareil
- uniquement des rapports d'erreur anonymes, pour pouvoir corriger un défaut

WikiTree Viewer est un compagnon de lecture pour WikiTree, pas une copie : l'arbre
que vous voyez ici est celui que la communauté entretient là-bas.
```

---

## Serbian (sr)

Written in Latin script, like the app. Play has a single Serbian entry (`sr`) and
takes the script from the text itself, so there is nothing to choose. The app
declares both `sr` and `sr-Latn` to Android and iOS, so phones set to Cyrillic
reach this text too - that is one listing for one app, not two.

**Title** (28/30)

```
WikiTree Viewer (nezvanično)
```

**Short description** (79/80)

```
WikiTree Viewer: istražite i podelite svoje ili porodično stablo poznatih osoba
```

**Full description**

```
WikiTree Viewer je nezvanična aplikacija samo za čitanje porodičnih stabala
objavljenih na WikiTree-u. Nije povezana sa WikiTree.com, a svi podaci o porodici
dolaze sa WikiTree-ovog javnog API-ja pod njihovim uslovima.

ZAŠTO SE WIKITREE ISPLATI
WikiTree je svetsko porodično stablo koje je izgradila zajednica: otvoreno je za
svakoga i besplatno - bez pretplate i bez plaćanja. To znači više nego što zvuči:
stablo koje danas možete čitati biće čitljivo i vašim unucima, umesto da bude
zaključano iza pretplate koja prestaje onog dana kada prestanete da plaćate. Ništa
što ste zabeležili ne nestaje zato što je račun ostao neplaćen.

PRONAĐITE LJUDE KOJI SU VEĆ TAMO
Unesite WikiTree ID ili nalepite link profila. Probajte Karađorđević-13 ili Tesla-1
da vidite kako radi: aplikacija crta porodicu oko te osobe kao stablo peščanog sata,
sa precima gore, potomcima dole, i fotografijama, datumima i mestima na svakoj
kartici.

POGLEDAJTE SVOJE STABLO
Najpre napravite svoje stablo na WikiTree.com - besplatno je - pa ga otvorite ovde,
prođite kroz njega i pošaljite ga porodici i prijateljima kao link koji mogu da
dodirnu.

NAPRAVLJENA ZA ČITANJE
- prevucite prstom da pomerite prikaz, skupite dva prsta da zumirate, dodirnite osobu
  da postane sredina stabla
- dugmad za nazad i zatvaranje, da nikada ne izgubite mesto dok istražujete
- držite osobu pritisnutu za detalje i link do celog profila na WikiTree-u
- engleski, nemački, španski, portugalski, francuski i srpski

ŠTA NE RADI
- bez naloga, bez prijave, bez reklama, bez analitike, bez praćenja
- samo čitanje: ništa se ne menja niti otprema, i nijedan podatak profila se ne čuva
  na uređaju
- samo anonimni izveštaji o rušenju, da bi kvar mogao da se ispravi

WikiTree Viewer je pratilac za čitanje WikiTree-a, ne njegova kopija: stablo koje
ovde vidite isto je ono koje zajednica tamo održava.
```

---

## App Store (iOS)

Apple's limits differ from Play's: **name 30**, **subtitle 30**, **promotional text
170**, **keywords 100**, **description 4000**. The counts below are measured, not
estimated (`build/_store_text.py` did it).

The name keeps *unofficial* for the same reason the Play title does - WikiTree's name
and logo are theirs, and a listing that looks official invites confusion and a
takedown request. `WikiTree Viewer` (15) fits too if the brackets are unwanted; the
first line of the description says it either way.

The promotional text is the only field that can be changed without submitting a new
version, so it is where a "what's new" line belongs between releases. Keep it one
line: Apple's box accepts newlines, but a stray one wraps badly on the product page.

Keywords are comma-separated with **no spaces after the commas**, and must not repeat
words the name and subtitle already carry (`wikitree`, `viewer`, `family`, `tree`) -
Apple indexes those regardless, so repeating them only wastes the hundred.

**Name** (28/30)

```
WikiTree Viewer (unofficial)
```

**Subtitle** (28/30)

```
Read-only family tree viewer
```

**Promotional text** (158/170)

```
New on the App Store: open any WikiTree profile as a family tree, tap anyone to re-centre, and share a link to the branch you are reading. No account, no ads.
```

**Keywords** (79/100)

```
genealogy,ancestry,ancestors,pedigree,lineage,roots,relatives,history,bloodline
```

**Description** (1768/4000)

```
WikiTree Viewer is an unofficial, read-only viewer for family trees published on WikiTree. It is not affiliated with WikiTree.com, and all family data comes from WikiTree's public API under their terms.

WHY WIKITREE IS WORTH YOUR TIME
WikiTree is a global, community-built family tree that is open to everyone and free to use - no subscription, no paywall. That matters more than it sounds: a tree you can read today will still be readable to your grandchildren, instead of living behind a subscription that ends the day the payments stop.

LOOK UP PEOPLE WHO ARE ALREADY THERE
Type a WikiTree ID or paste a profile link. Try Windsor-1 or Kennedy-96 to see how it works: the app draws the family around that person as an hourglass tree, with ancestors above, descendants below, and photos, dates and places on every card.

SEE YOUR OWN TREE
Build your own tree on WikiTree.com first - it is free - then open it here to walk through it on a phone, and send it to family and friends as a link they can tap.

MADE FOR READING
- drag to pan, pinch to zoom, tap anyone to make them the middle of the tree
- back and close, so exploring never loses your place
- long-press for details and a link to the full profile on WikiTree
- share the family you are looking at as a link that opens the same view
- English, German, Spanish, Portuguese, French and Serbian
- iPhone and iPad, light and dark

WHAT IT DOES NOT DO
- no account, no sign-in, no ads, no analytics, no tracking
- read-only: nothing is edited or uploaded, and no profile data is stored on your device
- only anonymous crash reports, so that a broken screen can be fixed

WikiTree Viewer is a reading companion for WikiTree, not a copy of it: the tree you visit here is the same one the community curates there.
```

Three things Apple checks that have no Play equivalent, beyond the text above: the
**App Privacy** questionnaire (Diagnostics → Crash Data, not linked, not tracking),
**export compliance** (`ITSAppUsesNonExemptEncryption` is already `false` in
`ios/Runner/Info.plist`), and screenshots at the sizes App Store Connect accepts
today - 1206x2622 or 1179x2556 on iPhone, 2064x2752 on the 13" iPad - which
`.github/workflows/ios-screenshots.yml` takes in the simulator. See
*docs/ios-release.md*.

---


## Before you publish

Play asks a few things this text does not cover, and they matter for review:

- **Privacy policy URL** (required by Play *and* by Apple, even for an app that
  collects nothing): `docs/privacy/index.html` in this repository is ready for
  GitHub Pages — Settings → Pages → *Deploy from a branch* → `main` / `/docs` —
  which serves it at `https://under3415.github.io/wikitree-viewer/privacy/`. Fill
  in the two highlighted placeholders (developer name and contact e-mail) first:
  a policy without a working contact address is rejected, and the e-mail in it is
  the address Play shows on your listing.

- **Data safety form**: the app collects nothing but anonymous crash diagnostics.
  Declare "Crash logs" as collected, not shared, for app functionality, and state
  that it is not linked to the user. Everything else is "no". The exact answers,
  for both Play and Apple, are in `store/data-safety.md`.
- **Ads**: no. **In-app purchases**: no, and the listing must not suggest otherwise.
- **App access**: no login, so answer "all functionality is available without
  special access" and give the reviewers nothing to sign in with.
- **Trademark**: keep the word *unofficial* visible in the title or the first line.
  WikiTree's terms do not grant the use of their name for an app that looks
  official, and the emblem in `art/` is derived from their logo.
- **Screenshots**: the tree of `Kennedy-96` with a couple of generations open shows
  the app better than any of the text above. Capture at 1080×1920, at least four,
  and use the same six languages for the screenshot captions if you want the
  full "localised" badge.
