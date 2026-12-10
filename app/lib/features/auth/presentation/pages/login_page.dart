import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fx_field.dart';
import '../bloc/auth_bloc.dart';
import 'auth_top_bar.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthFormCleared());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<AuthBloc>().add(
    AuthLoginRequested(email: _email.text, password: _password.text),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous is AuthLoggedOut &&
            previous.busy &&
            current is AuthLoggedIn,
        listener: (_, _) => TextInput.finishAutofillContext(),
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final errors = state is AuthLoggedOut
                  ? state.fieldErrors
                  : const <String, String>{};
              final busy = state is AuthLoggedOut && state.busy;
              final bloc = context.read<AuthBloc>();
              return PopScope(
                canPop: !busy,
                child: AuthPageBody(
                  footer: Center(
                    child: TextButton(
                      onPressed: busy
                          ? null
                          : () => context.pushReplacement('/register'),
                      style: TextButton.styleFrom(
                        overlayColor: AppColors.ink.withValues(alpha: 0.035),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: "Don't have an account? ",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            TextSpan(
                              text: 'Sign Up',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFFE3A900),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  children: [
                    AuthTopBar(enabled: !busy),
                    const SizedBox(height: 30),
                    Text(
                      'Sign In',
                      style: GoogleFonts.poppins(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        letterSpacing: -.6,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        text: 'Welcome back to ',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: const Color(0xFF9B9B9B),
                        ),
                        children: [
                          TextSpan(
                            text: 'FixIt',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFFE0A800),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 27),
                    FxField(
                      compact: true,
                      authStyle: true,
                      hint: 'Email',
                      semanticLabel: 'Email',
                      icon: 'mail',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      textInputAction: TextInputAction.next,
                      errorText: errors['email'],
                      onChanged: (_) =>
                          bloc.add(const AuthFieldEdited('email')),
                    ),
                    const SizedBox(height: 10),
                    FxField(
                      compact: true,
                      authStyle: true,
                      hint: 'Password',
                      semanticLabel: 'Password',
                      icon: 'lock',
                      controller: _password,
                      obscure: true,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      errorText: errors['password'],
                      onChanged: (_) =>
                          bloc.add(const AuthFieldEdited('password')),
                      onSubmitted: (_) {
                        if (!busy) _submit();
                      },
                    ),
                    if (errors['global'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          errors['global']!,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Semantics(
                          enabled: false,
                          label: 'Keep me signed in, not available yet',
                          child: Tooltip(
                            message: 'This setting is not available yet.',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0xFFD5D5D5),
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Keep me signed in',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: const Color(0xFFB5B5B5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Password recovery is not available yet.',
                                    ),
                                  ),
                                ),
                          style: TextButton.styleFrom(
                            overlayColor: AppColors.brand.withValues(
                              alpha: 0.12,
                            ),
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Forgot Password?',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFFE0A800),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    AuthPrimaryButton(
                      label: 'Sign In',
                      loading: busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 14),
                    AuthSocialOptions(enabled: !busy),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
