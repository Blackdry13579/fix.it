import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../router/root_key.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'fx_button.dart';

/// Feuille qui monte du bas (sur ordinateur : centrée, largeur limitée).
Future<T?> showFxSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 320),
      reverseDuration: Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            builder(ctx),
          ],
        ),
      ),
    ),
  );
}

/// Titre + sous-titre d'une feuille.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.display(18)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: AppText.body(13.5, color: AppColors.ink2)),
          ],
        ],
      ),
    );
  }
}

/// Boîte de dialogue : pastille ronde avec icône, titre, texte, boutons.
Future<T?> showFxDialog<T>(
  BuildContext context, {
  required String icon,
  required String title,
  required String text,
  required List<Widget> Function(BuildContext) actions,
  bool ok = false,
}) {
  return showDialog<T>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: ok ? AppColors.ok : AppColors.brand,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    icon,
                    size: 30,
                    color: ok ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.display(18),
              ),
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.ink2, height: 1.45),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  for (final (i, a) in actions(ctx).indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: a),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Dialogue d'information avec un seul bouton « OK ».
Future<void> showInfoDialog(
  BuildContext context, {
  required String icon,
  required String title,
  required String text,
  bool ok = true,
}) {
  return showFxDialog<void>(
    context,
    icon: icon,
    title: title,
    text: text,
    ok: ok,
    actions: (ctx) => [
      FxButton(
        label: 'OK',
        expand: true,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    ],
  );
}

/// Demande de confirmation. Renvoie true si la personne confirme.
Future<bool> confirmDialog(
  BuildContext context, {
  required String icon,
  required String title,
  required String text,
  required String confirmLabel,
  String cancelLabel = 'Annuler',
}) async {
  final res = await showFxDialog<bool>(
    context,
    icon: icon,
    title: title,
    text: text,
    actions: (ctx) => [
      FxButton(
        label: cancelLabel,
        style: FxButtonStyle.ghost,
        expand: true,
        onPressed: () => Navigator.of(ctx).pop(false),
      ),
      FxButton(
        label: confirmLabel,
        style: FxButtonStyle.dark,
        expand: true,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  return res ?? false;
}

final _errorStart = RegExp(
  r'^(Corrigez|Entrez|Choisissez|Ajoutez|Vous devez|E-mail|Écrivez|Indiquez|Envoyez|Ce |Cette|Veuillez|Impossible|Aucun|Un blocage)',
);

/// Message bref qui descend du haut de l'écran puis disparaît.
void showToast(BuildContext context, String message, {bool? isError}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay != null) _insertToast(overlay, message, isError: isError);
}

/// Pareil, sans contexte : utile quand l'écran a déjà changé (connexion, déconnexion).
void showToastRoot(String message) {
  final overlay = rootNavigatorKey.currentState?.overlay;
  if (overlay != null) _insertToast(overlay, message);
}

void _insertToast(OverlayState overlay, String message, {bool? isError}) {
  late OverlayEntry entry;
  var removed = false;
  void remove() {
    if (removed) return;
    removed = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _ToastView(
      message: message,
      error: isError ?? _errorStart.hasMatch(message),
      onDone: remove,
    ),
  );
  overlay.insert(entry);
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    required this.message,
    required this.error,
    required this.onDone,
  });

  final String message;
  final bool error;
  final VoidCallback onDone;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2400), widget.onDone);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  builder: (context, v, child) => Opacity(
                    opacity: v.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -24 * (1 - v)),
                      child: child,
                    ),
                  ),
                  child: Material(
                    color: AppColors.ink,
                    elevation: 8,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            widget.error ? 'alert' : 'check',
                            size: 20,
                            color: AppColors.brand,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.message,
                              style: AppText.body(
                                14,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
