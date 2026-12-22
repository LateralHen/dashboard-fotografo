// Tutto quello che l'utente ha scelto, e il salvataggio delle preferenze.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'foto.dart';
import 'scale.dart';

/// Da dove si è arrivati alla selezione nel menu a sinistra.
enum Via { generale, macchine, obiettivi }

const incroci = [
  (Dato.focale, Dato.diaframma),
  (Dato.focale, Dato.iso),
  (Dato.focale, Dato.tempo),
  (Dato.diaframma, Dato.iso),
  (Dato.diaframma, Dato.tempo),
  (Dato.tempo, Dato.iso),
];

String nomeIncrocio((Dato, Dato) c) => '${c.$1.nome[0].toUpperCase()}${c.$1.nome.substring(1)} × ${c.$2.nome}';

class Stato extends ChangeNotifier {
  Stato({File? preferenze}) : _file = preferenze ?? _filePreferenze();

  final File _file;
  String? cartella;
  bool leggendo = false;
  String? errore;
  List<Foto> foto = [];
  List<String> illeggibili = [];
  Set<String> spenti = {}, _visti = {};

  /// Vero quando c'è almeno un gruppo mai visto, quindi va chiesto cosa fare.
  bool daScegliere = false;

  Via via = Via.generale;
  String macchina = '', obiettivo = '';
  int scheda = 0, passo = 3;
  bool? _equivalente;
  bool centroLargo = true, matita = false;
  Set<int> heatmap = {0, 1, 2, 3};
  final Set<String> aperti = {'M', 'O'};

  static File _filePreferenze() {
    final e = Platform.environment;
    final base = Platform.isWindows
        ? e['APPDATA'] ?? '.'
        : Platform.isMacOS
        ? '${e['HOME']}/Library/Application Support'
        : e['XDG_CONFIG_HOME'] ?? '${e['HOME']}/.config';
    return File('$base${Platform.pathSeparator}dashboard-fotografo${Platform.pathSeparator}preferenze.json');
  }

  Future<void> avvia() async {
    try {
      final p = jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
      cartella = p['cartella'] as String?;
      spenti = {...(p['spenti'] as List).cast<String>()};
      _visti = {...(p['visti'] as List).cast<String>()};
      heatmap = {...(p['heatmap'] as List).cast<int>().where((i) => i >= 0 && i < incroci.length)};
    } catch (_) {
      // primo avvio, o file rovinato: si parte dai valori iniziali
    }
    if (cartella != null) await leggi();
  }

  void _salva() {
    try {
      _file.parent.createSync(recursive: true);
      _file.writeAsStringSync(
        jsonEncode({
          'cartella': cartella,
          'spenti': [...spenti],
          'visti': [..._visti],
          'heatmap': [...heatmap],
        }),
      );
    } on FileSystemException catch (e) {
      debugPrint('Preferenze non salvate: $e');
    }
  }

  Future<void> cambiaCartella(String nuova) {
    cartella = nuova;
    _salva();
    return leggi();
  }

  Future<void> leggi() async {
    leggendo = true;
    errore = null;
    notifyListeners();
    try {
      if (!Directory(cartella!).existsSync()) throw const FileSystemException('assente');
      final l = await leggiCartella(cartella!);
      foto = l.foto;
      illeggibili = l.illeggibili;
      if (foto.isEmpty) errore = 'In questa cartella non ci sono foto con i dati di scatto.';
      _nuoviGruppi();
      if (_scelte(macchina, obiettivo).isEmpty) vai(Via.generale);
    } on FileSystemException {
      foto = [];
      errore = 'La cartella $cartella non si apre. Controlla che il disco sia collegato.';
    }
    leggendo = false;
    notifyListeners();
  }

  /// La prima volta si accendono la firma più usata e le foto non firmate fatte
  /// con le stesse macchine. Dopo, un gruppo nuovo parte spento.
  void _nuoviGruppi() {
    final gruppi = {for (final f in foto) f.gruppo}, nuovi = gruppi.difference(_visti);
    daScegliere = nuovi.isNotEmpty;
    if (nuovi.isEmpty) return;
    if (gruppi.intersection(_visti).isNotEmpty) {
      spenti.addAll(nuovi);
      return;
    }
    final firme = conta(foto.where((f) => f.firma.isNotEmpty), (f) => f.firma);
    if (firme.isEmpty) return; // nessuna firma: tutto acceso
    final mia = firme.first.$1;
    final mie = {
      for (final f in foto)
        if (f.firma == mia) f.macchina,
    };
    spenti = {
      for (final f in foto)
        if (f.firma.isEmpty ? !mie.contains(f.macchina) : f.firma != mia) f.gruppo,
    };
  }

  void scegliGruppi(Set<String> nuoviSpenti) {
    final presenti = {for (final f in foto) f.gruppo};
    // I gruppi di un'altra cartella tengono la scelta fatta allora.
    spenti = {...spenti.difference(presenti), ...nuoviSpenti};
    _visti.addAll(presenti);
    daScegliere = false;
    _cache = null;
    if (_scelte(macchina, obiettivo).isEmpty) vai(Via.generale);
    _salva();
    notifyListeners();
  }

  List<Foto> get accese => [
    for (final f in foto)
      if (!spenti.contains(f.gruppo)) f,
  ];

  List<Foto> _scelte(String m, String o) => [
    for (final f in accese)
      if ((m.isEmpty || f.macchina == m) && (o.isEmpty || f.obiettivo == o)) f,
  ];

  List<Foto>? _cache;

  /// Le foto della vista attuale.
  List<Foto> get scelte => _cache ??= _scelte(macchina, obiettivo);

  @override
  void notifyListeners() {
    _cache = null;
    super.notifyListeners();
  }

  String get titolo {
    final p = via == Via.obiettivi ? [obiettivo, macchina] : [macchina, obiettivo];
    final t = p.where((x) => x.isNotEmpty).join(' › ');
    return t.isEmpty ? 'Generale' : t;
  }

  void vai(Via v, {String macchina = '', String obiettivo = ''}) {
    via = v;
    this.macchina = macchina;
    this.obiettivo = obiettivo;
    _equivalente = null;
    if (v != Via.generale && (macchina.isEmpty || obiettivo.isEmpty)) {
      aperti.add('${v == Via.macchine ? 'M' : 'O'}$macchina$obiettivo');
    }
    notifyListeners();
  }

  void apriChiudi(String k) {
    if (!aperti.remove(k)) aperti.add(k);
    notifyListeners();
  }

  void cambiaScheda(int i) {
    scheda = i;
    notifyListeners();
  }

  void cambiaPasso(int p) {
    passo = p;
    notifyListeners();
  }

  /// Dentro un obiettivo si legge la focale reale, altrove quella equivalente.
  bool get equivalente => _equivalente ?? obiettivo.isEmpty;
  set equivalente(bool v) {
    _equivalente = v;
    notifyListeners();
  }

  void cambiaCentro(bool v) {
    centroLargo = v;
    notifyListeners();
  }

  void apriMatita() {
    matita = !matita;
    notifyListeners();
  }

  void cambiaHeatmap(int i) {
    if (!heatmap.remove(i)) heatmap.add(i);
    _salva();
    notifyListeners();
  }
}
