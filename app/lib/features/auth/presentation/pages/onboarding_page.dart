import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fixit_logo.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/generated_art.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';

const _slides = [
  (
    'UN CAMPUS QUI AVANCE',
    'Une panne ?\nSignalez-la facilement.',
    'Décrivez le problème et indiquez son emplacement en quelques étapes.',
  ),
  (
    'TOUJOURS INFORMÉ',
    'Suivez votre\nsignalement.',
    'Consultez son avancement et retrouvez toutes les informations au même endroit.',
  ),
  (
    'ENSEMBLE, C’EST PLUS SIMPLE',
    'Un campus mieux\nentretenu.',
    'Les équipes prennent le relais pour remettre les espaces en état.',
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    context.read<SettingsCubit>().markOnboardingSeen();
    context.go('/login');
  }

  void _next() {
    if (_index == _slides.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 26),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const FixitLogo(size: 19),
                              TextButton(
                                onPressed: _finish,
                                child: Text(
                                  'Passer',
                                  style: AppText.body(
                                    14,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: (constraints.maxHeight * .57).clamp(
                              390.0,
                              480.0,
                            ),
                            child: PageView.builder(
                              controller: _controller,
                              itemCount: _slides.length,
                              onPageChanged: (index) =>
                                  setState(() => _index = index),
                              itemBuilder: (context, index) {
                                final (eyebrow, title, description) =
                                    _slides[index];
                                return Column(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF7F7F7),
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(20),
                                        child: SvgPicture.string(
                                          kOnboardingSvgs[index],
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 25),
                                    Text(
                                      eyebrow,
                                      textAlign: TextAlign.center,
                                      style: AppText.body(
                                        10.5,
                                        weight: FontWeight.w800,
                                        color: const Color(0xFF997400),
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        height: 1.2,
                                        letterSpacing: -.8,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      description,
                                      textAlign: TextAlign.center,
                                      style: AppText.body(
                                        14,
                                        color: AppColors.grey,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          Semantics(
                            label: 'Page ${_index + 1} sur ${_slides.length}',
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < _slides.length; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: i == _index ? 24 : 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: i == _index
                                          ? AppColors.ink
                                          : AppColors.line,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          FxButton(
                            label: _index == _slides.length - 1
                                ? 'Commencer'
                                : 'Continuer',
                            trailingIcon: 'arrowr',
                            expand: true,
                            onPressed: _next,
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
