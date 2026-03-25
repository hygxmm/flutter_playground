class VersionComparator {
  const VersionComparator();

  bool isBelow(String current, String baseline) {
    return compare(current, baseline) < 0;
  }

  bool isAtLeast(String current, String baseline) {
    return compare(current, baseline) >= 0;
  }

  int compare(String left, String right) {
    final leftParts = _parse(left);
    final rightParts = _parse(right);
    final maxLength = leftParts.length > rightParts.length
        ? leftParts.length
        : rightParts.length;

    for (var index = 0; index < maxLength; index += 1) {
      final leftPart = index < leftParts.length ? leftParts[index] : 0;
      final rightPart = index < rightParts.length ? rightParts[index] : 0;

      if (leftPart != rightPart) {
        return leftPart.compareTo(rightPart);
      }
    }

    return 0;
  }

  List<int> _parse(String version) {
    return version
        .split('.')
        .map((segment) => int.tryParse(segment) ?? 0)
        .toList(growable: false);
  }
}
