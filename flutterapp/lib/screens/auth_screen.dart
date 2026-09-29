import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';
import '../core/theme/colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';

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
      formWidget = ConfirmSignUpForm.custom(
        fields: [
          ConfirmSignUpFormField.verificationCode(),
        ],
      );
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

  final isSignIn = state.currentStep == AuthenticatorStep.signIn;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Scaffold(
    resizeToAvoidBottomInset: true,
    backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
    body: Stack(
      children: [
        // ── 1. Edge-to-edge Background Image ──
        Positioned.fill(
          child: Image.asset(
            'assets/images/auth_bg.png',
            fit: BoxFit.cover,
          ),
        ),
        
        // ── 2. Dim overlay for readability ──
        Positioned.fill(
          child: Container(
            color: Colors.black.withValues(alpha: 0.65),
          ),
        ),

        // ── 3. Main Scrollable Content ──
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo
                  Container(
                    width: 80.w,
                    height: 80.w,
                    decoration: BoxDecoration(
                      color: kFigmaTerracotta,
                      borderRadius: BorderRadius.circular(24.r),
                      boxShadow: [
                        BoxShadow(
                          color: kFigmaTerracotta.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: Offset(0, 8.h),
                        ),
                      ],
                    ),
                    child: Icon(Icons.kitchen_rounded, color: kFigmaWhite, size: 38.sp),
                  ).animate().scale(duration: 450.ms, curve: Curves.easeOutBack).fade(duration: 300.ms),

                  SizedBox(height: 24.h),

                  // Headline
                  Text(
                    'KitchenOS',
                    style: GoogleFonts.fraunces(
                      fontSize: 36.sp,
                      fontWeight: FontWeight.w800,
                      color: kFigmaWhite,
                      letterSpacing: -0.8,
                    ),
                  ).animate().fade(delay: 100.ms, duration: 400.ms).slideY(begin: 0.15),

                  SizedBox(height: 6.h),

                  Text(
                    isSignIn
                        ? 'Welcome back to your smart kitchen'
                        : 'Set up your smart kitchen account',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.workSans(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      color: kFigmaCream2.withValues(alpha: 0.8),
                      height: 1.4,
                    ),
                  ).animate().fade(delay: 150.ms, duration: 400.ms),

                  SizedBox(height: 32.h),

                  // ── Floating Transparent Form ──
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        brightness: Brightness.dark,
                        disabledColor: Colors.white.withValues(alpha: 0.5), // Forces disabled text (like the email) to be visible white
                        colorScheme: const ColorScheme.dark(
                          primary: kFigmaTerracotta,
                          onSurface: Colors.white, 
                          onSurfaceVariant: Colors.white,
                          onBackground: Colors.white,
                        ),
                        scaffoldBackgroundColor: Colors.transparent,
                        textTheme: Theme.of(context).textTheme.copyWith(
                          titleMedium: GoogleFonts.workSans(color: Colors.white),
                          titleSmall: GoogleFonts.workSans(color: Colors.white),
                          bodyLarge: GoogleFonts.workSans(color: Colors.white),
                          bodyMedium: GoogleFonts.workSans(color: Colors.white),
                        ),
                        inputDecorationTheme: InputDecorationTheme(
                          filled: true,
                          fillColor: WidgetStateColor.resolveWith((states) {
                            if (states.contains(WidgetState.disabled)) {
                              return Colors.transparent;
                            }
                            return Colors.white.withValues(alpha: 0.12);
                          }),
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          labelStyle: GoogleFonts.workSans(
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                          floatingLabelStyle: GoogleFonts.workSans(
                            color: kFigmaWhite,
                            fontWeight: FontWeight.w600,
                          ),
                          hintStyle: GoogleFonts.workSans(
                              color: Colors.white54),
                          contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: const BorderSide(color: kFigmaDanger, width: 2),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16.r),
                            borderSide: const BorderSide(color: kFigmaDanger, width: 2),
                          ),
                        ),
                        elevatedButtonTheme: ElevatedButtonThemeData(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kFigmaTerracotta,
                            foregroundColor: kFigmaWhite,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 18.h),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                            textStyle: GoogleFonts.workSans(
                                fontSize: 16.sp, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                          ),
                        ),
                        textButtonTheme: TextButtonThemeData(
                          style: TextButton.styleFrom(
                            foregroundColor: kFigmaTerracotta,
                            textStyle: GoogleFonts.workSans(
                                fontWeight: FontWeight.w600, fontSize: 14.sp),
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.currentStep == AuthenticatorStep.confirmSignUp && state.username.isNotEmpty) ...[
                            TextFormField(
                              initialValue: state.username,
                              enabled: false,
                              style: GoogleFonts.workSans(
                                color: Colors.white,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Email',
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                disabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16.r),
                                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                                ),
                              ),
                            ),
                            SizedBox(height: 16.h),
                          ],
                          formWidget,
                          
                          SizedBox(height: 20.h),
                          
                          // Footer Toggles
                          Row(
                            children: [
                              Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.15))),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                child: Text(
                                  'OR',
                                  style: GoogleFonts.workSans(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.15))),
                            ],
                          ),
                          
                          SizedBox(height: 12.h),

                          if (isSignIn)
                            TextButton(
                              onPressed: () => state.changeStep(AuthenticatorStep.signUp),
                              child: RichText(
                                text: TextSpan(
                                  text: "Don't have an account? ",
                                  style: GoogleFonts.workSans(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14.sp,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: "Sign Up",
                                      style: GoogleFonts.workSans(
                                        color: kFigmaTerracotta,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (state.currentStep == AuthenticatorStep.signUp)
                            TextButton(
                              onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                              child: RichText(
                                text: TextSpan(
                                  text: "Already have an account? ",
                                  style: GoogleFonts.workSans(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14.sp,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: "Sign In",
                                      style: GoogleFonts.workSans(
                                        color: kFigmaTerracotta,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (state.currentStep == AuthenticatorStep.confirmSignUp)
                            TextButton(
                              onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                              child: Text(
                                'Back to Sign In',
                                style: GoogleFonts.workSans(
                                  color: kFigmaTerracotta,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.sp,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ).animate().fade(delay: 200.ms, duration: 450.ms).slideY(begin: 0.12),

                  SizedBox(height: 24.h),

                  Text(
                    'Your smart kitchen, beautifully organised.',
                    style: GoogleFonts.workSans(
                      fontSize: 12.sp,
                      color: kFigmaWhite.withValues(alpha: 0.6),
                      fontStyle: FontStyle.italic,
                    ),
                  ).animate().fade(delay: 350.ms, duration: 500.ms),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
