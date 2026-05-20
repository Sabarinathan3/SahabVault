import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_input_field.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/animated_list_item.dart';
import '../main_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final auth = AuthService();
  bool isLoading = false;

  void login() async {
    final emailText = email.text.trim();
    final passwordText = password.text.trim();
    
    if (emailText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auth.errors.email_required'.tr())));
      return;
    }
    if (passwordText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auth.errors.password_required'.tr())));
      return;
    }

    setState(() => isLoading = true);

    try {
      await auth.signIn(emailText, passwordText);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          FadeSlideRoute(page: const MainScreen()),
        );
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedListItem(
                  index: 0,
                  child: const Icon(Icons.shield_outlined, size: 64, color: AppColors.primary),
                ),
                const SizedBox(height: 24),
                AnimatedListItem(
                  index: 1,
                  child: Text(
                    'auth.welcome'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedListItem(
                  index: 2,
                  child: Text(
                    'auth.subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ),
                const SizedBox(height: 48),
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
                    label: 'auth.login'.tr(),
                    isLoading: isLoading,
                    onPressed: login,
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedListItem(
                  index: 6,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        FadeSlideRoute(page: const SignupScreen()),
                      );
                    },
                    child: Text('auth.create_account'.tr()),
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