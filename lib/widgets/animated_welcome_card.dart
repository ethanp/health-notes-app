import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:health_notes/theme/app_theme.dart';
import 'package:health_notes/theme/spacing.dart';

class const AnimatedWelcomeCard({
  required final String title,
  required final String message,
  required final IconData icon,
  final Color? iconColor,
  final Widget? action,
  final bool showAnimation = true,
}) extends StatefulWidget {
  @override
  State<AnimatedWelcomeCard> createState() => _AnimatedWelcomeCardState();
}

class _AnimatedWelcomeCardState()
    extends State<AnimatedWelcomeCard>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _floatController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _floatAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    if (widget.showAnimation) {
      _pulseController.repeat(reverse: true);
      _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: AnimationLimiter(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: AnimationConfiguration.toStaggeredList(
              duration: AppAnimation.slow,
              childAnimationBuilder: (widget) => SlideAnimation(
                horizontalOffset: 50.0,
                child: FadeInAnimation(child: widget),
              ),
              children: [
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _pulseAnimation,
                    _floatAnimation,
                  ]),
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _floatAnimation.value * 4),
                      child: Transform.scale(
                        scale: _pulseAnimation.value,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.l),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                (widget.iconColor ?? EColors.accent).withValues(
                                  alpha: 0.1,
                                ),
                                (widget.iconColor ?? EColors.accent).withValues(
                                  alpha: 0.05,
                                ),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadius.extraLarge,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (widget.iconColor ?? EColors.accent)
                                    .withValues(alpha: 0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.icon,
                            size: 64,
                            color: widget.iconColor ?? EColors.accent,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                VSpace.l,
                Text(
                  widget.title,
                  style: EText.headline.medium,
                  textAlign: TextAlign.center,
                ),
                VSpace.m,
                Text(
                  widget.message,
                  style: EText.body.medium.secondary,
                  textAlign: TextAlign.center,
                ),
                if (widget.action != null) ...[VSpace.l, widget.action!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const AnimatedProgressCard({
  required final String title,
  required final String message,
  required final double progress,
  final Color? progressColor,
  final IconData? icon,
}) extends StatefulWidget {
  @override
  State<AnimatedProgressCard> createState() => _AnimatedProgressCardState();
}

class _AnimatedProgressCardState()
    extends State<AnimatedProgressCard>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      duration: AppAnimation.slow,
      vsync: this,
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: widget.progress)
        .animate(
          CurvedAnimation(
            parent: _progressController,
            curve: AppAnimation.curve,
          ),
        );
    _progressController.forward();
  }

  @override
  void didUpdateWidget(AnimatedProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _progressAnimation =
          Tween<double>(
            begin: oldWidget.progress,
            end: widget.progress,
          ).animate(
            CurvedAnimation(
              parent: _progressController,
              curve: AppAnimation.curve,
            ),
          );
      _progressController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ECard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  color: widget.progressColor ?? EColors.accent,
                  size: 24,
                ),
                HSpace.s,
              ],
              Expanded(child: Text(widget.title, style: EText.cardTitle)),
            ],
          ),
          VSpace.s,
          Text(widget.message, style: EText.body.small.tertiary),
          VSpace.m,
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(_progressAnimation.value * 100).toInt()}%',
                        style: EText.label.medium.copyWith(
                          color: widget.progressColor ?? EColors.accent,
                        ),
                      ),
                      Text('${widget.progress * 100}%', style: EText.caption),
                    ],
                  ),
                  VSpace.s,
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: EColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _progressAnimation.value,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              widget.progressColor ?? EColors.accent,
                              (widget.progressColor ?? EColors.accent)
                                  .withValues(alpha: 0.7),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.small),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
