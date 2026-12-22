// Lettore EXIF minimale, portato da quello in Go (cartella lettore/).
// Formati: CR3, JPG, RAF e i RAW basati su TIFF (CR2, NEF, ARW, DNG, PEF, ORF, RW2).
// Legge soltanto: i file si aprono sempre in sola lettura.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _modello = 0x0110, _autore = 0x013B, _exifIFD = 0x8769;
const _posa = 0x829A, _apertura = 0x829D, _iso = 0x8827, _isoEsteso = 0x8832;
const _data = 0x9003, _focale = 0x920A, _larghezza = 0xA002, _densita = 0xA20E;
const _unita = 0xA210, _focale35 = 0xA405, _proprietario = 0xA430, _lente = 0xA434;

const _utili = {
  _modello, _autore, _exifIFD, _posa, _apertura, _iso, _isoEsteso, _data, //
  _focale, _larghezza, _densita, _unita, _focale35, _proprietario, _lente,
};

class Exif {
  final Map<int, String> _testi = {};
  final Map<int, double> _numeri = {};

  String get modello => _testi[_modello] ?? '';
  String get obiettivo => _testi[_lente] ?? '';
  String get data => _testi[_data] ?? '';
  double get focale => _numeri[_focale] ?? 0;
  double get diaframma => _numeri[_apertura] ?? 0;
  double get tempo => _numeri[_posa] ?? 0;

  String get firma {
    final autore = _testi[_autore] ?? '';
    return autore.isNotEmpty ? autore : _testi[_proprietario] ?? '';
  }

  /// Oltre 65535 il campo ISO classico si satura: vale quello esteso.
  double get iso {
    final base = _numeri[_iso] ?? 0, esteso = _numeri[_isoEsteso] ?? 0;
    return base >= 65535 && esteso > base ? esteso : base;
  }

  /// Fattore di crop: dalla focale equivalente, se la macchina la scrive,
  /// altrimenti dalla larghezza del sensore. Vale 0 se non si può ricavare.
  double get crop {
    final eq = _numeri[_focale35] ?? 0;
    if (focale > 0 && eq > 0) return eq / focale;
    final mm = _numeri[_unita] == 3 ? 10 : 25.4;
    final d = _numeri[_densita] ?? 0, l = _numeri[_larghezza] ?? 0;
    return d > 0 && l > 0 ? 36 / (l / d * mm) : 0;
  }
}

/// Lancia un'eccezione se il file non si legge o non ha dati EXIF.
Exif leggiExif(String percorso) {
  final f = File(percorso).openSync();
  try {
    final r = _Lettore(f)..leggiTutto();
    if (r.exif.modello.isEmpty) throw const FormatException('nessun dato EXIF');
    return r.exif;
  } finally {
    f.closeSync();
  }
}

class _Lettore {
  _Lettore(this.f) : lungo = f.lengthSync();
  final RandomAccessFile f;
  final int lungo;
  final exif = Exif();

  ByteData leggi(int pos, int n) {
    if (pos < 0 || n < 0 || pos + n > lungo) throw const FormatException('file troncato');
    f.setPositionSync(pos);
    final b = f.readSync(n);
    if (b.length != n) throw const FormatException('file troncato');
    return ByteData.sublistView(b);
  }

  String testo(ByteData b, int da, int n) => latin1.decode(Uint8List.sublistView(b, da, da + n));

  void leggiTutto() {
    final t = leggi(0, 88);
    if (testo(t, 4, 4) == 'ftyp') {
      cr3();
    } else if (t.getUint16(0) == 0xFFD8) {
      jpeg(0);
    } else if (testo(t, 0, 8) == 'FUJIFILM') {
      jpeg(t.getUint32(84));
    } else {
      tiff(0);
    }
  }

  /// Chiama [trovato] per ogni box ISO; se restituisce false si ferma.
  void box(int inizio, int fine, bool Function(String tipo, int da, int a) trovato) {
    for (var pos = inizio; pos + 8 <= fine;) {
      final h = leggi(pos, 8);
      var n = h.getUint32(0), testa = 8;
      if (n == 1) {
        n = leggi(pos + 8, 8).getUint64(0);
        testa = 16;
      } else if (n == 0) {
        n = fine - pos;
      }
      if (n < testa || !trovato(testo(h, 4, 4), pos + testa, pos + n)) return;
      pos += n;
    }
  }

  static const _uuidCanon = [
    0x85, 0xc0, 0xb6, 0x87, 0x82, 0x0f, 0x11, 0xe0, //
    0x81, 0x11, 0xf4, 0xce, 0x46, 0x2b, 0x6a, 0x48,
  ];

  /// Nei CR3 i dati stanno in moov > uuid Canon > CMT1 e CMT2.
  void cr3() => box(0, lungo, (tipo, da, a) {
    if (tipo != 'moov') return true;
    box(da, a, (tipo, da, a) {
      if (tipo != 'uuid') return true;
      final id = leggi(da, 16);
      for (var i = 0; i < 16; i++) {
        if (id.getUint8(i) != _uuidCanon[i]) return true;
      }
      box(da + 16, a, (tipo, da, _) {
        if (tipo == 'CMT1' || tipo == 'CMT2') tiff(da);
        return true;
      });
      return false;
    });
    return false;
  });

  void jpeg(int base) {
    for (var pos = base + 2; ;) {
      final h = leggi(pos, 10);
      if (h.getUint8(0) != 0xFF || h.getUint8(1) == 0xDA) return;
      if (h.getUint8(1) == 0xE1 && testo(h, 4, 6) == 'Exif\x00\x00') return tiff(pos + 10);
      pos += 2 + h.getUint16(2);
    }
  }

  void tiff(int base) {
    final h = leggi(base, 8);
    final ordine = switch (testo(h, 0, 2)) {
      'II' => Endian.little,
      'MM' => Endian.big,
      _ => throw const FormatException('formato non riconosciuto'),
    };
    ifd(base, h.getUint32(4, ordine), ordine);
    final sotto = exif._numeri.remove(_exifIFD);
    if (sotto != null) ifd(base, sotto.toInt(), ordine);
  }

  static const _dimensioni = {1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 7: 1, 9: 4, 10: 8, 13: 4};

  void ifd(int base, int pos, Endian o) {
    final quante = leggi(base + pos, 2).getUint16(0, o);
    final voci = leggi(base + pos + 2, 12 * quante);
    for (var i = 0; i < voci.lengthInBytes; i += 12) {
      final id = voci.getUint16(i, o), tipo = voci.getUint16(i + 2, o);
      if (!_utili.contains(id)) continue;
      final n = voci.getUint32(i + 4, o) * (_dimensioni[tipo] ?? 0);
      if (n == 0 || n > 4096) continue;
      ByteData d;
      if (n > 4) {
        try {
          d = leggi(base + voci.getUint32(i + 8, o), n);
        } on FormatException {
          continue; // un campo rovinato non fa perdere gli altri
        }
      } else {
        d = ByteData.sublistView(voci, i + 8, i + 12);
      }
      switch (tipo) {
        case 2:
          final b = Uint8List.sublistView(d, 0, n), fine = b.indexOf(0);
          exif._testi[id] = utf8.decode(b.sublist(0, fine < 0 ? n : fine), allowMalformed: true).trim();
        case 3:
          exif._numeri[id] = d.getUint16(0, o).toDouble();
        case 4 || 13:
          exif._numeri[id] = d.getUint32(0, o).toDouble();
        case 5:
          final den = d.getUint32(4, o);
          if (den != 0) exif._numeri[id] = d.getUint32(0, o) / den;
      }
    }
  }
}
