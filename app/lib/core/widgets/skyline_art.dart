import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'generated_art.dart';

/// Les immeubles du campus au coucher du soleil (pages d'ouverture).
class SkylineArt extends StatelessWidget {
  const SkylineArt({super.key, this.height = 230});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: SvgPicture.string(
        kSkylineSvg,
        fit: BoxFit.cover,
        alignment: Alignment.bottomCenter,
      ),
    );
  }
}
