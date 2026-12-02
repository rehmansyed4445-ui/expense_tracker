import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/ambient_background.dart';
import '../widgets/spendora_brand.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _headerFade;
  late final Animation<Offset> _headerSlide;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _copyFade;
  late final Animation<Offset> _copySlide;
  late final Animation<double> _ctaFade;
  late final Animation<Offset> _ctaSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _headerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );
    _headerSlide =
        Tween<Offset>(begin: const Offset(0, -0.15), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.40, curve: Curves.easeOutCubic),
          ),
        );

    _cardFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.14, 0.58, curve: Curves.easeOut),
    );
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.14, 0.62, curve: Curves.easeOutCubic),
          ),
        );

    _copyFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 0.76, curve: Curves.easeOut),
    );
    _copySlide = Tween<Offset>(begin: const Offset(0, 0.10), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.32, 0.80, curve: Curves.easeOutCubic),
          ),
        );

    _ctaFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 1.0, curve: Curves.easeOut),
    );
    _ctaSlide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.48, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _stagger({
    required Animation<double> fade,
    required Animation<Offset> slide,
    required Widget child,
  }) {
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: s.surface,
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _stagger(
                  fade: _headerFade,
                  slide: _headerSlide,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SpendoraLockup(markSize: 38, fontSize: 21),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: s.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: s.primary.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: s.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'OFFLINE READY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: s.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                _stagger(
                  fade: _cardFade,
                  slide: _cardSlide,
                  child: const _PreviewPlate(),
                ),
                const SizedBox(height: 28),
                _stagger(
                  fade: _copyFade,
                  slide: _copySlide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Know exactly where\nyour money goes.',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.9,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'A quiet ledger for spending, balances and upcoming bills. '
                        'Start locally right away, and sync effortlessly when you sign in.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.52,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                _stagger(
                  fade: _ctaFade,
                  slide: _ctaSlide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Actions(auth: widget.auth),
                      const SizedBox(height: 16),
                      const _TrustRow(),
                    ],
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

class _PreviewPlate extends StatelessWidget {
  const _PreviewPlate();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const cardTealDark = Color(0xFF083A33);
    const cardTealLight = Color(0xFF10544A);
    const mintAccent = Color(0xFF83C7AC);
    const creamText = Color(0xFFF7EFE0);

    return Container(
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: cardTealDark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top rich balance banner
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cardTealLight, cardTealDark],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'TOTAL BALANCE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: creamText.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: mintAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: mintAccent.withValues(alpha: 0.30),
                        ),
                      ),
                      child: const Text(
                        'Nov 2026',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: mintAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const SpendoraMark(size: 24),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '₹ 1,24,500',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.1,
                    height: 1.05,
                    color: creamText,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),

          // Recent activity rows
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: const [
                _Row(
                  icon: Icons.restaurant_outlined,
                  title: 'Dinner at Taj',
                  meta: 'Food · 28 Nov',
                  amount: '− ₹ 2,400',
                  isCredit: false,
                ),
                SizedBox(height: 12),
                _Row(
                  icon: Icons.south_west_rounded,
                  title: 'Salary received',
                  meta: 'Salary · 27 Nov',
                  amount: '+ ₹ 85,000',
                  isCredit: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.meta,
    required this.amount,
    required this.isCredit,
  });

  final IconData icon;
  final String title;
  final String meta;
  final String amount;
  final bool isCredit;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final creditColor = s.primary;

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isCredit
                ? creditColor.withValues(alpha: 0.10)
                : s.surfaceContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 16,
            color: isCredit ? creditColor : s.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: s.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                style: TextStyle(fontSize: 11, color: s.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: isCredit ? creditColor : s.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.auth});
  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final loading = auth.signingIn;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: loading ? null : auth.signInAsGuest,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                label: const Text('Continue as guest'),
              ),
            ),
            const SizedBox(height: 11),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: loading
                    ? null
                    : () async {
                        final ok = await auth.signInWithGoogle();
                        if (!ok &&
                            context.mounted &&
                            auth.signInError != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              content: Text(auth.signInError!),
                            ),
                          );
                        }
                      },
                style: OutlinedButton.styleFrom(
                  backgroundColor: s.surfaceContainerLowest,
                  side: BorderSide(color: s.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                child: loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: s.primary,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: s.primary.withValues(alpha: 0.10),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              'G',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: s.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Sign in with Google',
                            style: TextStyle(color: s.onSurface),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final style = TextStyle(fontSize: 11.5, color: s.onSurfaceVariant);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded, size: 14, color: s.onSurfaceVariant),
        const SizedBox(width: 6),
        Text('No account needed', style: style),
        Container(
          width: 1,
          height: 12,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: s.outlineVariant,
        ),
        Icon(Icons.cloud_outlined, size: 14, color: s.onSurfaceVariant),
        const SizedBox(width: 6),
        Text('Syncs when you sign in', style: style),
      ],
    );
  }
}
