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

  final isSignIn = state.currentStep == AuthenticatorStep.signIn;

  return Scaffold(
    resizeToAvoidBottomInset: true,
    backgroundColor: kFigmaCharcoal,
    body: Stack(
      children: [
        // 1. Edge-to-edge Background Image
        Positioned.fill(
          child: Image.asset(
            'assets/images/auth_bg.png',
            fit: BoxFit.cover,
          ),
        ),
        
        // 2. Dim overlay for readability
        Positioned.fill(
          child: Container(
            color: Colors.black.withValues(alpha: 0.65),
          ),
        ),

        // 3. Main Content
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Logo ───────────────────────────────────────────────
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
                    child: Icon(Icons.kitchen_rounded,
                        color: kFigmaWhite, size: 38.sp),
                  )
                      .animate()
                      .scale(duration: 450.ms, curve: Curves.easeOutBack)
                      .fade(duration: 300.ms),

                  SizedBox(height: 24.h),

                  // ── Headline ────────────────────────────────────────────
                  Text(
                    'KitchenOS',
                    style: GoogleFonts.fraunces(
                      fontSize: 36.sp,
                      fontWeight: FontWeight.w800,
                      color: kFigmaWhite,
                      letterSpacing: -0.8,
                    ),
                  )
                      .animate()
                      .fade(delay: 100.ms, duration: 400.ms)
                      .slideY(begin: 0.15),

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
                  )
                      .animate()
                      .fade(delay: 150.ms, duration: 400.ms),

                  SizedBox(height: 32.h),

                  // ── Glassmorphic Form Card ──────────────────────────────
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24.r),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                      child: Container(
                        width: double.infinity,
                        padding:
                            EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
                        decoration: BoxDecoration(
                          color: kFigmaWhite.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(24.r),
                          border: Border.all(color: kFigmaWhite.withValues(alpha: 0.15), width: 1.5),
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            scaffoldBackgroundColor: Colors.transparent,
                            textTheme: Theme.of(context).textTheme.apply(
                                  bodyColor: kFigmaWhite,
                                  displayColor: kFigmaWhite,
                                ),
                            inputDecorationTheme: InputDecorationTheme(
                              filled: true,
                              fillColor: kFigmaWhite.withValues(alpha: 0.08),
                              floatingLabelBehavior: FloatingLabelBehavior.never,
                              labelStyle: GoogleFonts.workSans(
                                  color: kFigmaCream2.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w500),
                              hintStyle: GoogleFonts.workSans(
                                  color: kFigmaCream2.withValues(alpha: 0.6)),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20.w, vertical: 18.h),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: BorderSide(color: kFigmaWhite.withValues(alpha: 0.1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: BorderSide(color: kFigmaWhite.withValues(alpha: 0.1)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: const BorderSide(
                                    color: kFigmaTerracotta, width: 2),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: const BorderSide(
                                    color: kFigmaDanger, width: 2),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: const BorderSide(
                                    color: kFigmaDanger, width: 2),
                              ),
                            ),
                            elevatedButtonTheme: ElevatedButtonThemeData(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kFigmaTerracotta,
                                foregroundColor: kFigmaWhite,
                                elevation: 8,
                                shadowColor: kFigmaTerracotta.withValues(alpha: 0.5),
                                padding: EdgeInsets.symmetric(vertical: 18.h),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16.r)),
                                textStyle: GoogleFonts.workSans(
                                    fontSize: 16.sp, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                              ),
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: kFigmaWhite,
                                textStyle: GoogleFonts.workSans(
                                    fontWeight: FontWeight.w600, fontSize: 14.sp),
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              formWidget,
                              SizedBox(height: 20.h),
                              Row(
                                children: [
                                  Expanded(child: Divider(color: kFigmaWhite.withValues(alpha: 0.2))),
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                                    child: Text(
                                      'OR',
                                      style: GoogleFonts.workSans(
                                        color: kFigmaWhite.withValues(alpha: 0.5),
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: kFigmaWhite.withValues(alpha: 0.2))),
                                ],
                              ),
                              SizedBox(height: 12.h),
                              if (isSignIn)
                                TextButton(
                                  onPressed: () => state.changeStep(AuthenticatorStep.signUp),
                                  child: Text(
                                    "Don't have an account? Sign Up",
                                    style: GoogleFonts.workSans(
                                      color: kFigmaWhite,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                )
                              else if (state.currentStep == AuthenticatorStep.signUp)
                                TextButton(
                                  onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                  child: Text(
                                    'Already have an account? Sign In',
                                    style: GoogleFonts.workSans(
                                      color: kFigmaWhite,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                )
                              else if (state.currentStep == AuthenticatorStep.confirmSignUp)
                                TextButton(
                                  onPressed: () => state.changeStep(AuthenticatorStep.signIn),
                                  child: Text(
                                    'Back to Sign In',
                                    style: GoogleFonts.workSans(
                                      color: kFigmaWhite,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ).animate().fade(delay: 200.ms, duration: 450.ms).slideY(begin: 0.12),

                  SizedBox(height: 20.h),

                  // Footer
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
