/// "38" for whole hours, "37.5" otherwise: hours to read, rounded to one
/// decimal.
String hoursLabel(double hours) => hours == hours.roundToDouble()
    ? hours.toStringAsFixed(0)
    : hours.toStringAsFixed(1);
