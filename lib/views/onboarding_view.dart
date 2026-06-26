import 'package:flutter/material.dart';
import 'package:crud/theme.dart';
import 'package:crud/services/auth_service.dart';
import 'package:crud/views/expenses_view.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> with TickerProviderStateMixin {
  double _dragPosition = 0.0;
  bool _isCompleted = false;

  late AnimationController _slideBackController;
  late Animation<double> _slideBackAnimation;

  @override
  void initState() {
    super.initState();
    _slideBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _slideBackController.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxDistance) {
    if (_isCompleted) return;
    setState(() {
      _dragPosition += details.delta.dx;
      if (_dragPosition < 0) _dragPosition = 0;
      if (_dragPosition > maxDistance) _dragPosition = maxDistance;
    });
  }

  void _onDragEnd(DragEndDetails details, double maxDistance) {
    if (_isCompleted) return;

    // Si pasó del 85% de la distancia, se considera completado
    if (_dragPosition >= maxDistance * 0.85) {
      _completeOnboarding(maxDistance);
    } else {
      // Si no llegó, regresa al inicio con una animación suave
      _slideBackAnimation = Tween<double>(
        begin: _dragPosition,
        end: 0.0,
      ).animate(
        CurvedAnimation(parent: _slideBackController, curve: Curves.easeOutCubic),
      )..addListener(() {
          setState(() {
            _dragPosition = _slideBackAnimation.value;
          });
        });

      _slideBackController.reset();
      _slideBackController.forward();
    }
  }

  Future<void> _completeOnboarding(double finalPosition) async {
    setState(() {
      _isCompleted = true;
      _dragPosition = finalPosition; // Snap al final
    });

    // Guardar estado en SharedPreferences
    await AuthService.instance.setOnboardingCompleted(true);

    // Pequeño delay para mostrar el check iluminado y luego navegar
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const ExpensesView(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;

    return Scaffold(
      body: Stack(
        children: [
          // Fondo oscuro degradado sutil
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0D140D),
                  AppColors.background,
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ilustración Central (Generated Asset)
                  Expanded(
                    child: Center(
                      child: Container(
                        constraints: BoxConstraints(
                          maxHeight: screenHeight * 0.42,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.08),
                              blurRadius: 40,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: Image.asset(
                            'assets/images/finance_illustration.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Bloque de Título
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REDEFINE SUCCESS',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          letterSpacing: 0.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Pequeño ícono circular de billetera estilizado
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceAlt,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.5),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.wallet,
                              size: 14,
                              color: AppColors.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'EMPOWER',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'YOUR FINANCES',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          color: AppColors.accent, // verde lima destacado
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Subtítulo
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(
                          text: 'Your Growth',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: ', Our Commitment. Empowering Financial Growth, One Step Forward.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Deslizador Horizontal Interactivo
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final sliderWidth = constraints.maxWidth;
                      const handleSize = 56.0;
                      const padding = 4.0;
                      final maxDistance = sliderWidth - handleSize - (padding * 2);

                      return Container(
                        height: 64,
                        width: sliderWidth,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: AppColors.surfaceAlt,
                            width: 1.5,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Texto estático de fondo "Get Started"
                            Opacity(
                              opacity: (1 - (_dragPosition / maxDistance)).clamp(0.2, 1.0),
                              child: const Text(
                                'Get Started',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            // Meta o Target circular del checkmark a la derecha
                            Positioned(
                              right: padding,
                              child: Container(
                                height: handleSize,
                                width: handleSize,
                                decoration: BoxDecoration(
                                  color: _isCompleted 
                                      ? AppColors.accent 
                                      : AppColors.surfaceAlt,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check,
                                  color: _isCompleted 
                                      ? Colors.black 
                                      : AppColors.textSecondary.withValues(alpha: 0.5),
                                  size: 20,
                                ),
                              ),
                            ),
                            // Handle deslizable a la izquierda
                            Positioned(
                              left: padding + _dragPosition,
                              child: GestureDetector(
                                onHorizontalDragUpdate: (details) => _onDragUpdate(details, maxDistance),
                                onHorizontalDragEnd: (details) => _onDragEnd(details, maxDistance),
                                child: Container(
                                  height: handleSize,
                                  width: handleSize,
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.accent.withValues(alpha: 0.4),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    color: Colors.black,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
