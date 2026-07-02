import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';
import 'animated_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App Logo / Title
                    Container(
                      width: 80.w, height: 80.w,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24.r),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                            blurRadius: 30.r, offset: Offset(0, 10.h),
                          ),
                        ],
                        border: Border.all(color: cardBorder, width: 1.5.w),
                      ),
                      child: Icon(Icons.kitchen_rounded, color: Colors.white, size: 40.sp),
                    ),
                    
                    SizedBox(height: 24.h),
                    
                    Text(
                      'Welcome to KitchenOS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        letterSpacing: -0.5,
                      ),
                    ),

                    SizedBox(height: 8.h),

                    Text(
                      state.currentStep == AuthenticatorStep.signIn 
                          ? 'Sign in to access your smart kitchen'
                          : 'Create an account to get started',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                        color: subTextColor,
                      ),
                    ),
                    
                    SizedBox(height: 40.h),
                    
                    // Enhanced Glassmorphism Card
                    ClipRRect(
                      borderRadius: BorderRadius.circular(32.r),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
                          decoration: BoxDecoration(
                            // Ultra-light frosted glass background
                            color: cardColor,
                            borderRadius: BorderRadius.circular(32.r),
                            border: Border.all(
                              color: cardBorder,
                              width: 1.5.w,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 40.r,
                                spreadRadius: -5.r,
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
                                contentPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20.r),
                                  borderSide: BorderSide(color: inputBorderColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20.r),
                                  borderSide: BorderSide(color: inputBorderColor),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20.r),
                                  borderSide: BorderSide(color: focusBorderColor, width: 2.w),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20.r),
                                  borderSide: BorderSide(color: Colors.redAccent, width: 2.w),
                                ),
                              ),
                              elevatedButtonTheme: ElevatedButtonThemeData(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: btnBgColor,
                                  foregroundColor: btnFgColor,
                                  elevation: 0,
                                  padding: EdgeInsets.symmetric(vertical: 18.h),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  textStyle: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                                ),
                              ),
                              textButtonTheme: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  foregroundColor: textColor,
                                  textStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                formWidget,
                                SizedBox(height: 24.h),
                                
                                // Divider
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: dividerColor)),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                                      child: Text('OR', style: TextStyle(color: subTextColor, fontSize: 12.sp, fontWeight: FontWeight.w600)),
                                    ),
                                    Expanded(child: Divider(color: dividerColor)),
                                  ],
                                ),
                                SizedBox(height: 16.h),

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
