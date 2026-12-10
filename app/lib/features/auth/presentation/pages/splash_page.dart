import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), _go);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go() {
    if (!mounted) return;
    final seen = context.read<SettingsCubit>().state.seenOnboarding;
    context.go(seen ? '/login' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _go,
      child: Stack(
        children: [
          const Positioned.fill(child: _ToolPattern()),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.scale(
                        scale: .9 + .1 * value,
                        child: child,
                      ),
                    ),
                    child: SizedBox(
                      width: (MediaQuery.sizeOf(context).width * .38).clamp(
                        130,
                        190,
                      ),
                      child: SvgPicture.string(_logo),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text.rich(
                    TextSpan(
                      style: AppText.body(15, weight: FontWeight.w700),
                      children: const [
                        TextSpan(text: 'Signalez une panne. '),
                        TextSpan(
                          text: 'On la répare.',
                          style: TextStyle(color: AppColors.brand),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 170,
                      height: 7,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 3800),
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 7,
                          backgroundColor: const Color(0xffe8e8e8),
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

const _logo = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 180 166">
<path fill="#161616" d="M7 60 L136 10 Q140 9 140 13 V57 Q140 60 136 60 H48 V72 H136 Q140 72 140 76 V87 Q140 90 136 90 H48 V157 Q48 160 45 160 H7 Q4 160 4 157 V64 Q4 61 7 60Z"/>
<path fill="#161616" d="M56 111 H65 V160 H56Z M71 111 H83 L94 128 L105 111 H117 L100 135 L118 160 H105 L94 142 L83 160 H70 L88 135Z"/>
<path fill="#ffbd00" d="M123 111 H133 V160 H123Z M138 111 H176 V121 H162 V160 H152 V121 H138Z"/>
</svg>''';

class _ToolPattern extends StatelessWidget {
  const _ToolPattern();
  static const _icons = <IconData>[
    LucideIcons.wrench,
    LucideIcons.hammer,
    LucideIcons.settings,
    LucideIcons.paintRoller,
    LucideIcons.drill,
    LucideIcons.hardHat,
    LucideIcons.plug,
    LucideIcons.lightbulb,
    LucideIcons.briefcase,
    LucideIcons.house,
    LucideIcons.brickWall,
    LucideIcons.paintBucket,
    LucideIcons.construction,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      return ClipRect(
        child: Stack(
          children: [
            for (var i = 0; i < 72; i++)
              Positioned(
                left: ((i % 6) + ((i * 13) % 9) / 20) * width / 6 - 12,
                top: ((i ~/ 6) + ((i * 7) % 9) / 20) * height / 12 - 8,
                child: Transform.rotate(
                  angle: ((i * 17) % 70 - 35) * 0.01745,
                  child: Icon(
                    _icons[(i * 7) % _icons.length],
                    size: 22 + (i % 3) * 9.0,
                    color: const Color(0xffe9e9e9),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
