import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Saisie d'un code PIN à 6 chiffres : points + pavé numérique.
/// Marche aussi avec le clavier de l'ordinateur (pratique sur Chrome).
class PinEntryView extends StatefulWidget {
  const PinEntryView({
    super.key,
    required this.titre,
    required this.onComplete,
    this.sousTitre,
    this.erreur,
    this.bloque = false,
    this.onBiometrie,
  });

  static const int longueur = 6;

  final String titre;
  final String? sousTitre;
  final String? erreur;
  final bool bloque;

  /// Appelé quand les 6 chiffres sont tapés. Renvoie false si le code est
  /// refusé : les points tremblent et la saisie est effacée.
  final Future<bool> Function(String pin) onComplete;

  /// Si non null, affiche le bouton empreinte digitale.
  final VoidCallback? onBiometrie;

  @override
  State<PinEntryView> createState() => _PinEntryViewState();
}

class _PinEntryViewState extends State<PinEntryView>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _occupe = false;
  late final AnimationController _tremblement = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _tremblement.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _ajouter(String chiffre) async {
    if (_occupe || widget.bloque || _pin.length >= PinEntryView.longueur) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _pin += chiffre);
    if (_pin.length < PinEntryView.longueur) return;

    setState(() => _occupe = true);
    final ok = await widget.onComplete(_pin);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      _tremblement.forward(from: 0);
    }
    setState(() {
      _pin = '';
      _occupe = false;
    });
  }

  void _effacer() {
    if (_occupe || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  KeyEventResult _clavier(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _effacer();
      return KeyEventResult.handled;
    }
    final c = event.character;
    if (c != null && c.length == 1 && '0123456789'.contains(c)) {
      _ajouter(c);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _clavier,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.titre,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (widget.sousTitre != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.sousTitre!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CerbereTheme.texteSecondaire),
            ),
          ],
          const SizedBox(height: 28),
          // Les 6 points, qui tremblent si le code est faux
          AnimatedBuilder(
            animation: _tremblement,
            builder: (context, child) {
              final t = _tremblement.value;
              final dx = sin(t * pi * 6) * 12 * (1 - t);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(PinEntryView.longueur, (i) {
                final rempli = i < _pin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rempli ? CerbereTheme.rouge : Colors.transparent,
                    border: Border.all(
                      color: rempli ? CerbereTheme.rouge : Colors.white38,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            height: 48,
            child: Center(
              child: _occupe
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.erreur ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CerbereTheme.rougeVif),
                    ),
            ),
          ),
          _Pave(
            actif: !_occupe && !widget.bloque,
            onChiffre: _ajouter,
            onEffacer: _effacer,
            onBiometrie: widget.onBiometrie,
          ),
        ],
      ),
    );
  }
}

class _Pave extends StatelessWidget {
  const _Pave({
    required this.actif,
    required this.onChiffre,
    required this.onEffacer,
    this.onBiometrie,
  });

  final bool actif;
  final void Function(String) onChiffre;
  final VoidCallback onEffacer;
  final VoidCallback? onBiometrie;

  @override
  Widget build(BuildContext context) {
    Widget touche(String c) => _Touche(
          onTap: actif ? () => onChiffre(c) : null,
          child: Text(
            c,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
          ),
        );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        children: [
          for (final ligne in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ligne.map(touche).toList(),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              onBiometrie != null
                  ? _Touche(
                      onTap: actif ? onBiometrie : null,
                      transparent: true,
                      child: const Icon(Icons.fingerprint, size: 32),
                    )
                  : const SizedBox(width: 76, height: 76),
              touche('0'),
              _Touche(
                onTap: actif ? onEffacer : null,
                transparent: true,
                child: const Icon(Icons.backspace_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Touche extends StatelessWidget {
  const _Touche({required this.child, this.onTap, this.transparent = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: transparent ? Colors.transparent : CerbereTheme.carte,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
