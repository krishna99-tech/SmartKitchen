import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';
import '../core/theme/colors.dart';
import 'animated_background.dart';

Widget? customAuthBuilder(BuildContext context, AuthenticatorState state) {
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
      return null;
  }

  final isDark = Theme.of(context).brightness == Brightness.dark;

  final textColor = isDark ? Colors.white : Colors.black87;
  final subTextColor = isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black54;
  final cardColor = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.4);
  final cardBorder = isDark ? Colors.white.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.1);
  final inputFillColor = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.6);
  final inputHintColor = isDark ? Colors.white.withValues(alpha: 0.3) : Colors.black38;
  final inputBorderColor = isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.1);
  final focusBorderColor = isDark ? const Color(0xFF00E5FF) : Theme.of(context).primaryColor;
  final btnBgColor = isDark ? Colors.white : Colors.black;
  final btnFgColor = isDark ? Colors.black : Colors.white;
  final dividerColor = isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black12;

  return Scaffold(
    resizeToAvoidBottomInset: false,
    body: Stack(
      fit: StackFit.expand,
      children: [
        // 1. Static Mesh Gradient Background
        const StaticMeshBackground(),

        // 2. Main Content
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App Logo / Title
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                            blurRadius: 30, offset: const Offset(0, 10),
                          ),
                        ],
                        border: Border.all(color: cardBorder, width: 1.5),
                      ),
                      child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 40),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    Text(
                      'Welcome to KitchenOS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        letterSpacing: -0.5,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      state.currentStep == AuthenticatorStep.signIn 
                          ? 'Sign in to access your smart kitchen'
                          : 'Create an account to get started',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: subTextColor,
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Enhanced Glassmorphism Card
                    ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                          decoration: BoxDecoration(
                            // Ultra-light frosted glass background
                            color: cardColor,
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: cardBorder,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 40,
                                spreadRadius: -5,
                              ),
                            ],
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              scaffoldBackgroundColor: Colors.transparent,
                              textTheme: Theme.of(context).textTheme.apply(
                                bodyColor: textColor,
                                displayColor: textColor,
                              ),
                              inputDecorationTheme: InputDecorationTheme(
                                filled: true,
                                // Input field glassmorphism
                                fillColor: inputFillColor,
                                labelStyle: TextStyle(color: subTextColor),
                                floatingLabelBehavior: FloatingLabelBehavior.never,
                                hintStyle: TextStyle(color: inputHintColor),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(color: inputBorderColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(color: inputBorderColor),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(color: focusBorderColor, width: 2),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: const BorderSide(color: Colors.redAccent, width: 2),
                                ),
                              ),
                              elevatedButtonTheme: ElevatedButtonThemeData(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: btnBgColor,
                                  foregroundColor: btnFgColor,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                                ),
                              ),
                              textButtonTheme: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  foregroundColor: textColor,
                                  textStyle: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                formWidget,
                                const SizedBox(height: 24),
                                
                                // Divider
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: dividerColor)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text('OR', style: TextStyle(color: subTextColor, fontSize: 12, fontWeight: FontWeight.w600)),
                                    ),
                                    Expanded(child: Divider(color: dividerColor)),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Footer Toggles
                                if (state.currentStep == AuthenticatorStep.signIn)
                                  TextButton(
                                    onPressed: () => state.changeStep(AuthenticatorStep.signUp),
                                    child: const Text("Don't have an account? Sign Up"),
                                  )
                                else if (state.currentStep == AuthenticatorStep.signUp)
                                  TextButton(
                                    onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                    child: const Text("Already have an account? Sign In"),
                                  )
                                else if (state.currentStep == AuthenticatorStep.confirmSignUp)
                                  TextButton(
                                    onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                    child: const Text("Back to Sign In"),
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
      ],
    ),
  );
}
