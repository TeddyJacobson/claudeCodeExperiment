import 'package:flutter/widgets.dart';

/// The screen's width divided by the phone's font size setting: how much room
/// there really is for text. Layouts with little to spare change below some
/// value of this, on a narrow phone or with a large font size.
double textRoom(BuildContext context) =>
    MediaQuery.widthOf(context) / MediaQuery.textScalerOf(context).scale(1);
