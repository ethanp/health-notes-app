extension WholeNumberOrTrimmedDecimal on num {
  String get wholeNumberOrTrimmedDecimal {
    final number = toDouble();
    if (number.isNaN || number.isInfinite) {
      return number.toString();
    }
    if (number.truncateToDouble() == number) {
      return number.toInt().toString();
    }

    final plain = number.toString();
    if (plain.contains('e') || plain.contains('E')) {
      final expanded = number.toStringAsFixed(10);
      return expanded.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return plain;
  }
}
