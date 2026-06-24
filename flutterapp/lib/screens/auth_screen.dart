import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';
import '../core/theme/colors.dart';

Widget? customAuthBuilder(BuildContext context, AuthenticatorState state) {
  // We apply the custom layout to all standard steps.
  // The forms themselves (SignInForm, etc) are the default ones but styled by ThemeData
  // and constrained in our custom beautiful glassmorphic container.
  
  Widget formWidget;
  switch (state.currentStep) {
    case AuthenticatorStep.signIn:
      formWidget = SignInForm();
      break;
    case AuthenticatorStep.signUp:
      formWidget = SignUpForm.custom(
        fields: [
          SignUpFormField.name(required: true),
          SignUpFormField.email(required: true),
          SignUpFormField.password(),
          SignUpFormField.passwordConfirmation(),
        ],
      );
      break;
    case AuthenticatorStep.confirmSignUp:
      formWidget = ConfirmSignUpForm();
      break;
    case AuthenticatorStep.resetPassword:
      formWidget = ResetPasswordForm();
      break;
    case AuthenticatorStep.confirmResetPassword:
      formWidget = const ConfirmResetPasswordForm();
      break;
    default:
      return null; // Fallback to default full-screen UI for other steps
  }

  return Scaffold(
    resizeToAvoidBottomInset: false,
    body: Stack(
      fit: StackFit.expand,
      children: [
        // Background Image
        Image.asset(
          'assets/images/auth_bg.png',
          fit: BoxFit.cover,
        ),
        
        // Gradient overlay to darken image and add subtle tint
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                kSurface00.withValues(alpha: 0.6),
                kSurface00.withValues(alpha: 0.8),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        // Glassmorphism Blur
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // App Logo / Title
                      Container(
                        width: 70, height: 70,
                        decoration: BoxDecoration(
                          gradient: kVioletGradient,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: kNeonViolet.withValues(alpha: 0.4),
                              blurRadius: 20, offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 36),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'KitchenOS',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Glass Card for Form
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: kSurface01.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.1),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            // We wrap the Amplify form widget here
                            // By keeping it constrained in our styled container, it blends seamlessly.
                            child: Theme(
                              data: Theme.of(context).copyWith(
                                // Override specific theme elements for the form to match glassmorphism
                                scaffoldBackgroundColor: Colors.transparent,
                                textTheme: Theme.of(context).textTheme.apply(
                                  bodyColor: Colors.white,
                                  displayColor: Colors.white,
                                ),
                                inputDecorationTheme: Theme.of(context).inputDecorationTheme.copyWith(
                                  fillColor: kSurface02.withValues(alpha: 0.6),
                                  labelStyle: const TextStyle(color: Colors.white70),
                                  floatingLabelStyle: const TextStyle(color: kNeonCyan, fontWeight: FontWeight.bold),
                                  hintStyle: const TextStyle(color: Colors.white38),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(color: kNeonCyan, width: 2),
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  formWidget,
                                  const SizedBox(height: 16),
                                  
                                  // Footer Toggles
                                  if (state.currentStep == AuthenticatorStep.signIn)
                                    TextButton(
                                      onPressed: () => state.changeStep(AuthenticatorStep.signUp),
                                      child: const Text(
                                        "Don't have an account? Sign Up",
                                        style: TextStyle(color: kNeonCyan),
                                      ),
                                    )
                                  else if (state.currentStep == AuthenticatorStep.signUp)
                                    TextButton(
                                      onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                      child: const Text(
                                        "Already have an account? Sign In",
                                        style: TextStyle(color: kNeonCyan),
                                      ),
                                    )
                                  else if (state.currentStep == AuthenticatorStep.confirmSignUp)
                                    TextButton(
                                      onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                      child: const Text(
                                        "Back to Sign In",
                                        style: TextStyle(color: kTextSecDark),
                                      ),
                                    ),
                                ],
                              ),
                            ),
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
      ],
    ),
  );
}
