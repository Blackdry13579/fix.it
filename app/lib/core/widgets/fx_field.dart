import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Petit titre en majuscules au-dessus d'un champ.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.hint, this.compact = false});

  final String text;
  final String? hint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: compact ? 11 : 16, bottom: compact ? 4 : 6),
      child: Text.rich(
        TextSpan(
          text: text.toUpperCase(),
          style: AppText.body(
            compact ? 11 : 12,
            weight: FontWeight.w700,
            color: AppColors.ink2,
            letterSpacing: 0.7,
          ),
          children: [
            if (hint != null)
              TextSpan(
                text: '  $hint',
                style: AppText.body(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.mute,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Champ de saisie blanc, bord arrondi, halo jaune quand il est actif.
class FxField extends StatefulWidget {
  const FxField({
    super.key,
    required this.hint,
    this.controller,
    this.icon,
    this.errorText,
    this.obscure = false,
    this.keyboardType,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
    this.semanticLabel,
    this.initialValue,
    this.compact = false,
    this.authStyle = false,
    this.autofillHints,
  });

  final String hint;
  final TextEditingController? controller;
  final String? icon;
  final String? errorText;
  final bool obscure;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final String? semanticLabel;
  final String? initialValue;
  final bool compact;
  final bool authStyle;
  final Iterable<String>? autofillHints;

  @override
  State<FxField> createState() => _FxFieldState();
}

class _FxFieldState extends State<FxField> {
  final _focus = FocusNode();
  late final TextEditingController _controller;
  late final bool _ownsController;
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ?? TextEditingController(text: widget.initialValue);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final focused = _focus.hasFocus;
    final borderColor = hasError
        ? AppColors.errorBorder
        : (focused ? AppColors.brand : AppColors.line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: widget.authStyle
              ? const BoxConstraints(minHeight: 44)
              : null,
          padding: EdgeInsets.symmetric(horizontal: widget.authStyle ? 12 : 14),
          decoration: BoxDecoration(
            color: hasError
                ? AppColors.errorBackground
                : (widget.authStyle ? const Color(0xFFF4F4F4) : Colors.white),
            borderRadius: BorderRadius.circular(
              widget.authStyle ? 9 : (widget.compact ? 10 : 16),
            ),
            border: Border.all(
              color: widget.authStyle && !hasError && !focused
                  ? Colors.transparent
                  : borderColor,
              width: 1.5,
            ),
            boxShadow: focused && !hasError
                ? const [BoxShadow(color: AppColors.brandSoft, spreadRadius: 4)]
                : const [],
          ),
          child: Row(
            crossAxisAlignment: widget.maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.icon != null)
                Padding(
                  padding: EdgeInsets.only(
                    right: 10,
                    top: widget.maxLines > 1 ? 14 : 0,
                  ),
                  child: AppIcon(
                    widget.icon!,
                    size: widget.authStyle ? 16 : 20,
                    color: widget.authStyle
                        ? const Color(0xFFAAAAAA)
                        : AppColors.ink2,
                  ),
                ),
              Expanded(
                child: Semantics(
                  textField: true,
                  label: widget.semanticLabel ?? widget.hint,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    obscureText: widget.obscure && _hidden,
                    keyboardType: widget.keyboardType,
                    autofillHints: widget.autofillHints,
                    maxLines: widget.obscure ? 1 : widget.maxLines,
                    minLines: widget.maxLines > 1 ? widget.maxLines : 1,
                    autofocus: widget.autofocus,
                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: widget.authStyle
                        ? GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.ink,
                          )
                        : AppText.body(widget.compact ? 14 : 15),
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      hintStyle: widget.authStyle
                          ? GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFFAAAAAA),
                            )
                          : AppText.body(
                              widget.compact ? 14 : 15,
                              color: AppColors.mute,
                            ),
                      border: InputBorder.none,
                      isDense: false,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: widget.authStyle
                            ? 8
                            : (widget.compact ? 11 : 15),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.obscure)
                IconButton(
                  tooltip: 'Afficher ou cacher le mot de passe',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: AppIcon(
                    'eye',
                    size: widget.authStyle ? 16 : 20,
                    color: widget.authStyle
                        ? const Color(0xFFAAAAAA)
                        : AppColors.ink2,
                  ),
                  constraints: widget.authStyle
                      ? const BoxConstraints(minWidth: 44, minHeight: 44)
                      : null,
                  padding: widget.authStyle ? EdgeInsets.zero : null,
                ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              widget.errorText!,
              style: AppText.body(
                13,
                weight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Barre de recherche arrondie (accueil et listes).
class FxSearchField extends StatelessWidget {
  const FxSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.compact = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          AppIcon('search', size: compact ? 18 : 20, color: AppColors.ink2),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.body(compact ? 14 : 15),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.body(
                  compact ? 14 : 15,
                  color: AppColors.mute,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  vertical: compact ? 10 : 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
