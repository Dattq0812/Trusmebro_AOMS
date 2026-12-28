import 'package:material_ui/material_ui.dart';

import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';

/// Overflow-safe apartment selector supporting long building names and large
/// system font/icon scaling.
class ApartmentDropdownField extends StatelessWidget {
  final List<ApartmentModel> apartments;
  final int? selectedId;
  final ValueChanged<int?>? onChanged;
  final String? labelText;

  const ApartmentDropdownField({
    super.key,
    required this.apartments,
    required this.selectedId,
    required this.onChanged,
    this.labelText,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: selectedId,
      isExpanded: true,
      selectedItemBuilder: (context) => apartments
          .map(
            (apt) => Align(
              alignment: Alignment.centerLeft,
              child: Text(
                apt.displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      items: apartments
          .map(
            (apt) => DropdownMenuItem<int>(
              value: apt.id,
              child: Text(
                apt.displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: labelText,
        prefixIcon: const Icon(Icons.home_work_outlined),
      ),
    );
  }
}
