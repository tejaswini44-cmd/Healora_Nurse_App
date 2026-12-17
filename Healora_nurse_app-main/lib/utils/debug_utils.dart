import 'dart:developer' as developer;

class DebugUtils {
  static void dumpObject(String tag, dynamic object) {
    developer.log('===== DUMP START: $tag =====', name: 'DebugUtils');

    if (object == null) {
      developer.log('Object is null', name: 'DebugUtils');
    } else if (object is Map) {
      _dumpMap(object);
    } else if (object is List) {
      _dumpList(object);
    } else {
      developer.log('Object: $object', name: 'DebugUtils');
    }

    developer.log('===== DUMP END: $tag =====', name: 'DebugUtils');
  }

  static void _dumpMap(Map map, {String prefix = ''}) {
    map.forEach((key, value) {
      if (value is Map) {
        developer.log('$prefix$key: {', name: 'DebugUtils');
        _dumpMap(value, prefix: '$prefix  ');
        developer.log('$prefix}', name: 'DebugUtils');
      } else if (value is List) {
        developer.log('$prefix$key: [', name: 'DebugUtils');
        _dumpList(value, prefix: '$prefix  ');
        developer.log('$prefix]', name: 'DebugUtils');
      } else {
        developer.log('$prefix$key: $value (${value?.runtimeType})',
            name: 'DebugUtils');
      }
    });
  }

  static void _dumpList(List list, {String prefix = ''}) {
    for (int i = 0; i < list.length; i++) {
      var item = list[i];
      if (item is Map) {
        developer.log('$prefix[$i]: {', name: 'DebugUtils');
        _dumpMap(item, prefix: '$prefix  ');
        developer.log('$prefix}', name: 'DebugUtils');
      } else if (item is List) {
        developer.log('$prefix[$i]: [', name: 'DebugUtils');
        _dumpList(item, prefix: '$prefix  ');
        developer.log('$prefix]', name: 'DebugUtils');
      } else {
        developer.log('$prefix[$i]: $item (${item?.runtimeType})',
            name: 'DebugUtils');
      }
    }
  }

  static void logDateComparison(String tag, DateTime date1, DateTime date2) {
    developer.log('===== DATE COMPARISON: $tag =====', name: 'DebugUtils');
    developer.log('Date 1: $date1', name: 'DebugUtils');
    developer.log('Date 2: $date2', name: 'DebugUtils');
    developer.log('Same year: ${date1.year == date2.year}', name: 'DebugUtils');
    developer.log('Same month: ${date1.month == date2.month}',
        name: 'DebugUtils');
    developer.log('Same day: ${date1.day == date2.day}', name: 'DebugUtils');
    developer.log('Same hour: ${date1.hour == date2.hour}', name: 'DebugUtils');
    developer.log('Same minute: ${date1.minute == date2.minute}',
        name: 'DebugUtils');
    developer.log('Same second: ${date1.second == date2.second}',
        name: 'DebugUtils');
    developer.log('isAtSameMomentAs: ${date1.isAtSameMomentAs(date2)}',
        name: 'DebugUtils');

    // Compare date-only (ignoring time)
    final date1DateOnly = DateTime(date1.year, date1.month, date1.day);
    final date2DateOnly = DateTime(date2.year, date2.month, date2.day);
    developer.log(
        'Date-only comparison: ${date1DateOnly.isAtSameMomentAs(date2DateOnly)}',
        name: 'DebugUtils');
    developer.log('===== END DATE COMPARISON =====', name: 'DebugUtils');
  }
}
