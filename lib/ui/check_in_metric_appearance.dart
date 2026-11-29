import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health_notes/models/check_in_metric.dart';
import 'package:health_notes/utils/rating_color.dart';

extension CheckInMetricAppearance on CheckInMetric {
  Color get color => Color(colorValue);

  IconData get icon {
    try {
      return IconData(
        iconCodePoint, // ignore: non_const_argument_for_const_parameter
        fontFamily: 'MaterialIcons',
      );
    } catch (_) {
      return Icons.circle_outlined;
    }
  }
}

extension MetricTypeAppearance on MetricType {
  Color improvementColor(int rating) => switch (this) {
    MetricType.lowerIsBetter => RatingColor.lowerIsBetter(rating),
    MetricType.middleIsBest => RatingColor.middleIsBest(rating),
    MetricType.higherIsBetter => RatingColor.redToGreen(rating),
  };
}

abstract final class MetricColorPalette() {
  static const List<Color> colors = EChartSeriesColors.all;
}

abstract final class MetricIconPalette() {
  static const List<IconData> icons = [
    Icons.favorite_border,
    Icons.water_drop,
    Icons.circle,
    Icons.bolt,
    Icons.favorite,
    Icons.bed,
    Icons.report,
    Icons.shopping_cart,
    Icons.visibility,
    Icons.star,
    Icons.local_fire_department,
    Icons.cloud,
    Icons.wb_sunny,
    Icons.nightlight_round,
    Icons.air,
    Icons.thermostat,
  ];
}
