import 'dart:math' as math;

import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Short-lived challenge shared by the phone and OTP routes.
final authOtpChallengeProvider = StateProvider<OtpChallenge?>((ref) => null);

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _controller = TextEditingController(text: '555 123 45 67');
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Telefon ile devam et',
      subtitle:
          'Hesabınızı güvenli biçimde oluşturmak için numaranızı doğrulayın.',
      child: Column(
        children: [
          TextField(
            key: const ValueKey('phone-field'),
            controller: _controller,
            enabled: !_submitting,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Telefon numarası',
              prefixText: '+90  ',
              prefixIcon: Icon(Icons.phone_iphone_rounded),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _AuthError(message: _errorMessage!),
          ],
          const Spacer(),
          _AuthButton(
            label: 'Doğrulama Kodu Gönder',
            isLoading: _submitting,
            onPressed: _requestOtp,
          ),
        ],
      ),
    );
  }

  Future<void> _requestOtp() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .requestOtp(_controller.text.trim());
      ref.read(authOtpChallengeProvider.notifier).state = challenge;
      if (!mounted) return;
      context.push('/auth/otp');
    } on DataException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Doğrulama kodu gönderilemedi. Lütfen tekrar deneyin.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController(text: demoOtpCode);
  bool _submitting = false;
  bool _resending = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final challenge = ref.watch(authOtpChallengeProvider);
    final phone = challenge?.phone ?? '+90 555 123 45 67';
    final displayedCode = challenge?.demoCode ?? demoOtpCode;
    return _AuthScaffold(
      title: 'Kodu doğrulayın',
      subtitle: '$phone numarasına gönderilen 6 haneli demo kodu girin.',
      child: Column(
        children: [
          TextField(
            key: const ValueKey('otp-field'),
            controller: _controller,
            enabled: !_submitting && !_resending,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
              letterSpacing: 10,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              counterText: '',
              helperText: 'Demo kod: $displayedCode',
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _AuthError(message: _errorMessage!),
          ],
          const SizedBox(height: 12),
          TextButton(
            onPressed: _submitting || _resending ? null : _resendOtp,
            child: Text(
              _resending ? 'Kod gönderiliyor…' : 'Kodu yeniden gönder',
            ),
          ),
          const Spacer(),
          _AuthButton(
            label: 'Doğrula',
            isLoading: _submitting,
            onPressed: _verifyOtp,
          ),
        ],
      ),
    );
  }

  Future<void> _verifyOtp() async {
    if (_submitting) return;
    final challenge = ref.read(authOtpChallengeProvider);
    if (challenge == null) {
      setState(
        () => _errorMessage =
            'Önce telefon numaranıza yeni bir doğrulama kodu gönderin.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      // Reset a previous presentation scenario before creating the new user so
      // applying the setting cannot replace the freshly entered phone number.
      ref.read(demoModeProvider.notifier).setUserVerified(false);
      await ref
          .read(authRepositoryProvider)
          .verifyOtp(challenge: challenge, code: _controller.text.trim());
      if (!mounted) return;
      context.push('/auth/profile');
    } on DataException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Kod doğrulanamadı. Lütfen bilgileri kontrol edin.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resending) return;
    final previous = ref.read(authOtpChallengeProvider);
    if (previous == null) {
      setState(
        () => _errorMessage =
            'Önce telefon numaranıza bir doğrulama kodu gönderin.',
      );
      return;
    }
    setState(() {
      _resending = true;
      _errorMessage = null;
    });
    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .requestOtp(previous.phone);
      ref.read(authOtpChallengeProvider.notifier).state = challenge;
      _controller.text = challenge.demoCode ?? demoOtpCode;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeni demo kodu gönderildi.')),
      );
    } on DataException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Kod yeniden gönderilemedi. Tekrar deneyin.',
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }
}

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() =>
      _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final _nameController = TextEditingController(text: 'Caner Aslan');
  final _emailController = TextEditingController(text: 'caner@cargo.demo');
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Profilinizi oluşturun',
      subtitle: 'Araçları keşfetmek için temel bilgilerinizi tamamlayın.',
      child: Column(
        children: [
          TextField(
            key: const ValueKey('profile-name-field'),
            controller: _nameController,
            enabled: !_submitting,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Ad soyad',
              hintText: 'Caner Aslan',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('profile-email-field'),
            controller: _emailController,
            enabled: !_submitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _completeProfile(),
            decoration: const InputDecoration(
              labelText: 'E-posta',
              hintText: 'caner@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accentLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.accent),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Üyelik herkese açıktır. Rezervasyon için sürücü doğrulaması daha sonra tamamlanır.',
                    style: TextStyle(height: 1.4, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _AuthError(message: _errorMessage!),
          ],
          const Spacer(),
          _AuthButton(
            label: 'CarGo’yu Keşfet',
            isLoading: _submitting,
            onPressed: _completeProfile,
          ),
        ],
      ),
    );
  }

  Future<void> _completeProfile() async {
    if (_submitting) return;
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (fullName.length < 3 || !email.contains('@')) {
      setState(
        () => _errorMessage = 'Geçerli ad soyad ve e-posta bilgisi girin.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      if (await repository.getCurrentUser() == null) {
        ref.read(demoModeProvider.notifier).setUserVerified(false);
        await repository.signInDemo();
      }
      await repository.updateProfile(fullName: fullName, email: email);
      ref.read(authOtpChallengeProvider.notifier).state = null;
      if (!mounted) return;
      context.go('/map');
    } on DataException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Profil oluşturulamadı. Lütfen tekrar deneyin.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const verticalPadding = 28.0;
            final visibleHeight = math.max(
              0.0,
              constraints.maxHeight - keyboardInset - verticalPadding,
            );
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(24, 8, 24, 20 + keyboardInset),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: visibleHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset('assets/branding/cargo_logo.png', width: 116),
                      const SizedBox(height: 28),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: isLoading
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed();
              },
        child: isLoading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
