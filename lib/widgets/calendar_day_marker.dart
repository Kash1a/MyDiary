import 'package:material_ui/material_ui.dart';

class CalendarDayMarker extends StatelessWidget {
  const CalendarDayMarker({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
