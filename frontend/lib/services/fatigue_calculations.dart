/// Only completed measurements participate. A missing distance is not zero.
Map<String, double> calculateFatigueMetrics(Map<String, num> inputs) {
  final result = <String, double>{};

  void rate(String key, num? metres, num? minutes) {
    if (metres == null || metres < 0 || !metres.isFinite) return;
    if (minutes == null || minutes <= 0 || !minutes.isFinite) return;
    result[key] = metres / minutes;
  }

  const segments = [1, 2, 3];
  for (final i in segments) {
    rate('dist_por_min_$i', inputs['dist_total_$i'], inputs['segmento_$i']);
  }

  double? total(String prefix) {
    var sum = 0.0;
    for (final i in segments) {
      final value = inputs['${prefix}_$i'];
      if (value == null || !value.isFinite || value < 0) return null;
      if (prefix == 'segmento' && value == 0) return null;
      sum += value;
    }
    return sum;
  }

  // The three non-overlapping durations cover the evaluated session.
  final minutes = total('segmento');
  rate('hsr_por_min', total('correr_alta_vel'), minutes);
  rate('hid_por_min', total('dist_alta_int'), minutes);
  rate('dist_sprint_por_min', inputs['dist_sprint'], minutes);

  final left = inputs['step_balance_l'];
  if (left != null && left >= 0 && left <= 100) {
    result['step_balance_r'] = 100.0 - left;
  }
  return result;
}
