import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';
import '../core/theme/colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';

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
    backgroundColor: kFigmaCream,
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kFigmaCream, kFigmaCream2],
        ),
      ),
      child: SafeArea(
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
                        color: kFigmaTerracotta.withValues(alpha: 0.3),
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
                    fontSize: 34.sp,
                    fontWeight: FontWeight.w700,
                    color: kFigmaCharcoal,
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
                    color: kFigmaCharcoalSoft,
                    height: 1.4,
                  ),
                )
                    .animate()
                    .fade(delay: 150.ms, duration: 400.ms),

                SizedBox(height: 32.h),

                // ── Form Card ──────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding:
                      EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
                  decoration: BoxDecoration(
                    color: kFigmaWhite,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(color: kFigmaLine, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: kFigmaCharcoal.withValues(alpha: 0.06),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      scaffoldBackgroundColor: Colors.transparent,
                      textTheme: Theme.of(context).textTheme.apply(
                            bodyColor: kFigmaCharcoal,
                            displayColor: kFigmaCharcoal,
                          ),
                      inputDecorationTheme: InputDecorationTheme(
                        filled: true,
                        fillColor: kFigmaCream2,
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        labelStyle: GoogleFonts.workSans(
                            color: kFigmaCharcoalSoft,
                            fontWeight: FontWeight.w500),
                        hintStyle: GoogleFonts.workSans(
                            color: kFigmaCharcoalSoft.withValues(alpha: 0.6)),
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 20.w, vertical: 18.h),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(color: kFigmaLine),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(color: kFigmaLine),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(
                              color: kFigmaTerracotta, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(
                              color: kFigmaDanger, width: 1.5),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(
                              color: kFigmaDanger, width: 1.5),
                        ),
                      ),
                      elevatedButtonTheme: ElevatedButtonThemeData(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kFigmaTerracotta,
                          foregroundColor: kFigmaWhite,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 18.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r)),
                          textStyle: GoogleFonts.workSans(
                              fontSize: 15.sp, fontWeight: FontWeight.w700),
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
                        formWidget,
                        SizedBox(height: 20.h),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: kFigmaLine)),
                            Padding(
                              padding:
                                  EdgeInsets.symmetric(horizontal: 12.w),
                              child: Text(
                                'OR',
                                style: GoogleFonts.workSans(
                                  color: kFigmaCharcoalSoft,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: kFigmaLine)),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        if (isSignIn)
                          TextButton(
                            onPressed: () => state.changeStep(AuthenticatorStep.signUp),
                            child: Text(
                              "Don't have an account? Sign Up",
                              style: GoogleFonts.workSans(
                                color: kFigmaTerracotta,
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
                                color: kFigmaTerracotta,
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
                                color: kFigmaTerracotta,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.sp,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
                    .animate()
                    .fade(delay: 200.ms, duration: 450.ms)
                    .slideY(begin: 0.12),

                SizedBox(height: 20.h),

                // Footer
                Text(
                  'Your smart kitchen, beautifully organised.',
                  style: GoogleFonts.workSans(
                    fontSize: 12.sp,
                    color: kFigmaCharcoalSoft.withValues(alpha: 0.7),
                    fontStyle: FontStyle.italic,
                  ),
                ).animate().fade(delay: 350.ms, duration: 500.ms),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
