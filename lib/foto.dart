// Una foto e la lettura di un'intera cartella.

import 'dart:io';
import 'dart:isolate';

import 'exif.dart';

class Foto {
  Foto({
    required this.percorso,
    required this.macchina,
    required this.obiettivo,
    required this.firma,
    required this.quando,
    required this.focale,
    required this.crop,
    required this.diaframma,
    required this.tempo,
    required this.iso,
  });

  final String percorso, macchina, obiettivo, firma, quando;

  /// 0 vuol dire che la foto non contiene quel dato.
  final double focale, crop, diaframma, tempo, iso;

  late final String nome = percorso.split(_separatore).last;
  late final String cartella = () {
    final p = percorso.split(_separatore);
    return p.length > 1 ? p[p.length - 2] : '';
  }();

  /// Le foto si accendono e spengono per macchina e firma.
  String get gruppo => '$macchina|$firma';
}

class Lettura {
  Lettura(this.foto, this.illeggibili);
  final List<Foto> foto;
  final List<String> illeggibili;
}

/// Windows accetta tutte e due le barre.
final _separatore = RegExp(Platform.isWindows ? r'[\\/]' : '/');

final _raw = RegExp(r'\.(cr3|cr2|nef|arw|dng|raf|orf|rw2|pef)$', caseSensitive: false);
final _jpg = RegExp(r'\.jpe?g$', caseSensitive: false);

/// Legge la cartella in un altro isolate, così la finestra non si blocca.
Future<Lettura> leggiCartella(String cartella) => Isolate.run(() => leggiCartellaSync(cartella));

Lettura leggiCartellaSync(String cartella) {
  final lette = <Foto>[], illeggibili = <String>[];
  for (final p in _elenca(Directory(cartella))) {
    try {
      final e = leggiExif(p);
      lette.add(
        Foto(
          percorso: p,
          macchina: nomeMacchina(e.modello),
          obiettivo: nomeObiettivo(e.obiettivo),
          firma: e.firma,
          quando: e.data,
          focale: e.focale,
          crop: cropNominale(e.crop),
          diaframma: e.diaframma,
          tempo: e.tempo,
          iso: e.iso,
        ),
      );
    } catch (_) {
      illeggibili.add(p);
    }
  }
  return Lettura(senzaDoppioni(lette), illeggibili);
}

Iterable<String> _elenca(Directory d) sync* {
  final List<FileSystemEntity> voci;
  try {
    voci = d.listSync(followLinks: false)..sort((a, b) => a.path.compareTo(b.path));
  } on FileSystemException {
    return; // cartella illeggibile: si va avanti
  }
  for (final v in voci) {
    if (v.path.split(_separatore).last.startsWith('.')) continue;
    if (v is Directory) {
      yield* _elenca(v);
    } else if (v is File && (_raw.hasMatch(v.path) || _jpg.hasMatch(v.path))) {
      yield v.path;
    }
  }
}

/// Toglie le copie dello stesso scatto e i JPG che hanno già il loro RAW.
/// Senza data non si può confrontare, quindi la foto si tiene.
List<Foto> senzaDoppioni(List<Foto> lette) {
  final viste = <String>{}, foto = <Foto>[];
  for (final vuoleRaw in [true, false]) {
    for (final f in lette) {
      if (_raw.hasMatch(f.nome) != vuoleRaw) continue;
      if (f.quando.isNotEmpty) {
        final scatto = '${f.macchina}|${f.quando}';
        final nome = f.nome.substring(0, f.nome.lastIndexOf('.')).toLowerCase();
        if (!vuoleRaw && viste.contains(scatto)) continue;
        if (!viste.add('$scatto|$nome')) continue;
        if (vuoleRaw) viste.add(scatto);
      }
      foto.add(f);
    }
  }
  return foto;
}

/// "Canon EOS R5m2" diventa "EOS R5 Mark II".
String nomeMacchina(String modello) {
  const romani = {'2': 'II', '3': 'III', '4': 'IV'};
  return modello
      .replaceFirst(RegExp(r'^Canon '), '')
      .replaceFirstMapped(RegExp(r'^(EOS .*\d)m([234])$'), (m) => '${m[1]} Mark ${romani[m[2]]}');
}

/// "RF-S18-150mm F3.5-6.3 IS STM" diventa "RF-S 18-150mm f/3.5-6.3 IS STM".
String nomeObiettivo(String o) {
  if (o.isEmpty) return 'Obiettivo sconosciuto';
  return o
      .replaceFirstMapped(RegExp(r'^(RF-S|RF|EF-S|EF-M|EF)(\d)'), (m) => '${m[1]} ${m[2]}')
      .replaceFirstMapped(RegExp(r' F(\d)'), (m) => ' f/${m[1]}');
}

/// Il crop ricavato dal sensore è quasi esatto (1,616): si porta al valore con
/// cui la macchina è venduta. Se manca si conta come full frame.
double cropNominale(double crop) {
  if (crop <= 0) return 1;
  for (final c in const [1.0, 1.3, 1.5, 1.6, 2.0, 2.7]) {
    if ((crop / c - 1).abs() < 0.03) return c;
  }
  return crop;
}
