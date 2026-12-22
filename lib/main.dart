import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import 'finestre.dart';
import 'menu.dart';
import 'schede.dart';
import 'stato.dart';
import 'tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(App(Stato()..avvia()));
}

class App extends StatelessWidget {
  const App(this.stato, {super.key});
  final Stato stato;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Dashboard del fotografo',
    debugShowCheckedModeBanner: false,
    theme: tema(Brightness.light),
    darkTheme: tema(Brightness.dark),
    home: Principale(stato),
  );
}

Future<void> scegliCartella(Stato s) async {
  final c = await getDirectoryPath(initialDirectory: s.cartella, confirmButtonText: 'Usa questa cartella');
  if (c != null) await s.cambiaCartella(c);
}

class Principale extends StatefulWidget {
  const Principale(this.stato, {super.key});
  final Stato stato;

  @override
  State<Principale> createState() => _PrincipaleState();
}

class _PrincipaleState extends State<Principale> {
  Stato get s => widget.stato;
  bool _aperta = false;

  @override
  void initState() {
    super.initState();
    s.addListener(_chiedi);
  }

  @override
  void dispose() {
    s.removeListener(_chiedi);
    super.dispose();
  }

  /// Apre da sola la scelta delle foto quando c'è un gruppo mai visto.
  void _chiedi() {
    if (!s.daScegliere || s.leggendo || _aperta) return;
    _aperta = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await mostraSelettore(context, s);
      _aperta = false;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) => Scaffold(
      body: s.foto.isEmpty
          ? _Benvenuto(s)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 280, child: MenuLaterale(s)),
                Expanded(child: Vista(s)),
              ],
            ),
    ),
  );
}

class _Benvenuto extends StatelessWidget {
  const _Benvenuto(this.s);
  final Stato s;

  @override
  Widget build(BuildContext context) {
    if (s.leggendo) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Leggo le foto…')],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dove sono le tue foto?', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 10),
            Text(
              s.errore ??
                  "Scegli la cartella: l'app legge i dati di scatto, sottocartelle comprese, e non modifica nulla.",
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => scegliCartella(s), child: const Text('Scegli la cartella')),
          ],
        ),
      ),
    );
  }
}
