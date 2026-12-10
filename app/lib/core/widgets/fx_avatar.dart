import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../utils/format.dart';

/// Rond gris avec les initiales.
class FxAvatar extends StatelessWidget {
  const FxAvatar(this.name, {super.key, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: avatarColorOf(name),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initialsOf(name),
        style: AppText.body(
          size * 0.36,
          weight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
