import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fx_field.dart';
import '../bloc/auth_bloc.dart';
import 'auth_top_bar.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _terms = false;

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthFormCleared());
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<AuthBloc>().add(
    AuthRegisterRequested(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      acceptedTerms: _terms,
    ),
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
                          : () => context.pushReplacement('/login'),
                      style: TextButton.styleFrom(
                        overlayColor: AppColors.ink.withValues(alpha: 0.035),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: 'Already have an account? ',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            TextSpan(
                              text: 'Sign In',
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
                    AuthTopBar(fallback: '/login', enabled: !busy),
                    const SizedBox(height: 30),
                    Text(
                      'Sign Up',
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
                        text: 'Create your account on ',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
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
                      hint: 'Full Name',
                      semanticLabel: 'Full Name',
                      icon: 'user',
                      controller: _name,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      errorText: errors['name'],
                      onChanged: (_) => bloc.add(const AuthFieldEdited('name')),
                    ),
                    const SizedBox(height: 10),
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
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      errorText: errors['password'],
                      onChanged: (_) =>
                          bloc.add(const AuthFieldEdited('password')),
                      onSubmitted: (_) {
                        if (!busy) _submit();
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Use at least 8 characters',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFFB5B5B5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      button: true,
                      checked: _terms,
                      label: 'I agree to the terms of use',
                      child: InkWell(
                        onTap: busy
                            ? null
                            : () {
                                setState(() => _terms = !_terms);
                                bloc.add(const AuthFieldEdited('terms'));
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 15,
                                height: 15,
                                decoration: BoxDecoration(
                                  color: _terms ? AppColors.ink : Colors.white,
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(
                                    color: _terms
                                        ? AppColors.ink
                                        : const Color(0xFFCFCFCF),
                                  ),
                                ),
                                child: _terms
                                    ? const Icon(
                                        Icons.check,
                                        size: 12,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'I agree to the terms of use',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: const Color(0xFF8F8F8F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (errors['terms'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          errors['terms']!,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.error,
                          ),
                        ),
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
                    const SizedBox(height: 16),
                    AuthPrimaryButton(
                      label: 'Sign Up',
                      loading: busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 14),
                    AuthSocialOptions(enabled: !busy, signUp: true),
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
