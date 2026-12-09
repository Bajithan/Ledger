import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Displays formatted LKR amounts with Geist Mono and tabular figures,
/// scaling down rather than truncating digits on narrow screens.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.text, {
    super.key,
    this.style,
    this.color,
    this.textAlign,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String text;
  final TextStyle? style;
  final Color? color;
  final TextAlign? textAlign;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? context.typo.monoMd;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: 1,
        softWrap: false,
        style: color != null ? baseStyle.copyWith(color: color) : baseStyle,
      ),
    );
  }
}
