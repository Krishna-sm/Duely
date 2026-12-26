import 'package:material_ui/material_ui.dart';

class DateFormField extends FormField<DateTime> {
  DateFormField({
    super.key,
    required String label,
    required ValueChanged<DateTime?> onChanged,
    super.initialValue,
    super.validator,
    DateTime? earliest,
    bool clearable = false,
  }) : super(
         builder: (field) {
           final value = field.value;

           void change(DateTime? date) {
             field.didChange(date);
             onChanged(date);
           }

           Future<void> pick() async {
             final firstDate = earliest ?? DateTime(1900);
             final start = value ?? DateTime.now();
             final picked = await showDatePicker(
               context: field.context,
               initialDate: start.isBefore(firstDate) ? firstDate : start,
               firstDate: firstDate,
               lastDate: DateTime(2200),
             );
             if (picked != null && field.mounted) change(picked);
           }

           return Semantics(
             button: true,
             child: InkWell(
               onTap: pick,
               child: InputDecorator(
                 isEmpty: value == null,
                 decoration: InputDecoration(
                   labelText: label,
                   errorText: field.errorText,
                   border: const OutlineInputBorder(),
                   suffixIcon: clearable && value != null
                       ? IconButton(
                           tooltip: 'Clear ${label.toLowerCase()}',
                           icon: const Icon(Icons.clear),
                           onPressed: () => change(null),
                         )
                       : const Icon(Icons.calendar_today),
                 ),
                 child: value == null
                     ? null
                     : Text(
                         MaterialLocalizations.of(field.context)
                             .formatShortDate(value),
                       ),
               ),
             ),
           );
         },
       );
}
