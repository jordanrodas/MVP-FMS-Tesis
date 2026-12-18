import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

typedef MetricHelp = ({String meaning, String source, String example});

class MetricHelpButton extends StatelessWidget {
  const MetricHelpButton({super.key, required this.label, required this.help});

  final String label;
  final MetricHelp help;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Información: $label',
      icon: const Icon(Icons.info_outline_rounded, size: 21),
      color: AppColors.primaryLime,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppSpacing.minTouchTarget),
      ),
      onPressed: () {
        FocusScope.of(context).unfocus();
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: AppColors.surfaceCard,
          constraints: const BoxConstraints(maxWidth: 560),
          builder: _buildSheet,
        );
      },
    );
  }

  Widget _buildSheet(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(label, style: text.titleLarge),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar información',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Divider(height: AppSpacing.lg),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('¿Qué significa?', style: text.titleSmall),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(help.meaning, style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    Text('¿Cómo se obtiene?', style: text.titleSmall),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(help.source, style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Ejemplo',
                      style: text.titleSmall?.copyWith(
                        color: AppColors.primaryLime,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(help.example, style: text.bodyLarge),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
