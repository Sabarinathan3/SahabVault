import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_input_field.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/animated_list_item.dart';
import '../main_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final fullName = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final auth = AuthService();
  bool isLoading = false;

  void signup() async {
    final nameText = fullName.text.trim();
    final emailText = email.text.trim();
    final passwordText = password.text.trim();
    
    if (nameText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auth.errors.name_required'.tr())));
      return;
    }
    
    if (emailText.isEmpty || !emailText.contains('@') || !emailText.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auth.errors.email_required'.tr())));
      return;
    }

    if (passwordText.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auth.errors.password_required'.tr())));
      return;
    }

    setState(() => isLoading = true);

    try {
      await auth.signUp(
        emailText, 
        passwordText,
        data: {
          'full_name': nameText,
          'residency_country': 'UAE', // Default to UAE to satisfy any DB constraints
        },
      );
      
      // Try to auto-login. This will fail if Supabase requires email confirmation.
      try {
        await auth.signIn(emailText, passwordText);
        
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            FadeSlideRoute(page: const MainScreen()),
            (route) => false,
          );
        }
      } catch (signInError) {
        if (signInError.toString().contains('Email not confirmed')) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account created! Please check your email to verify your account.'),
                backgroundColor: AppColors.riskLow,
                duration: Duration(seconds: 5),
              ),
            );
            Navigator.pop(context);
          }
        } else {
          rethrow;
        }
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().contains('AuthException') 
            ? e.toString().split('message: ')[1].split(',')[0] 
            : e.toString();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgWhite,
      appBar: AppBar(
        backgroundColor: AppColors.bgWhite,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedListItem(
                  index: 0,
                  child: Text(
                    'auth.create_account'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedListItem(
                  index: 1,
                  child: Text(
                    'auth.subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ),
                const SizedBox(height: 48),
                AnimatedListItem(
                  index: 2,
                  child: AppInputField(
                    controller: fullName,
                    label: 'auth.full_name'.tr(),
                    prefixIcon: Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedListItem(
                  index: 3,
                  child: AppInputField(
                    controller: email,
                    label: 'auth.email'.tr(),
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedListItem(
                  index: 4,
                  child: AppInputField(
                    controller: password,
                    label: 'auth.password'.tr(),
                    prefixIcon: Icons.lock_outline,
                    obscure: true,
                  ),
                ),
                const SizedBox(height: 32),
                AnimatedListItem(
                  index: 5,
                  child: PrimaryButton(
                    label: 'auth.create_account'.tr(),
                    isLoading: isLoading,
                    onPressed: signup,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
