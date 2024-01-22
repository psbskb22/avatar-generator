String enumToString(Object o) => o.toString().split('.').last;

List<String> enumToList(List<dynamic> _enumList) =>
    _enumList.map((value) => enumToString(value).replaceAll('_', '-')).toList();

extension StringCasingExtension on String {
  String toCapitalized() =>
      length > 0 ? '${this[0].toUpperCase()}${substring(1)}' : '';
  String get toTitleCase => replaceAll(RegExp(' +'), ' ')
      .replaceAll('_', ' ')
      .split(" ")
      .map((str) => str.toCapitalized())
      .join(" ");
}
