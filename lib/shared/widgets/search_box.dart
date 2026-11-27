import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import 'buttons.dart';

/// The hero search: a field with a search icon and the orange Search button under it
/// (on the web the button sits inside the field; under 520px it drops below, full width).
class SearchBox extends StatelessWidget {
  const SearchBox({
    super.key,
    required this.controller,
    required this.onSubmit,
    this.hint = 'Search any album or artist',
    this.focusNode,
    this.onChanged,
    this.showButton = true,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String>? onChanged;
  final String hint;
  final FocusNode? focusNode;
  final bool showButton;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      textInputAction: TextInputAction.search,
      onSubmitted: (v) => onSubmit(v.trim()),
      onChanged: onChanged,
      style: CrText.ui(size: 16),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, color: CrColors.muted, size: 20),
        constraints: const BoxConstraints(minHeight: 56),
        contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 14),
      ),
    );
    if (!showButton) return Semantics(label: 'Search albums or artists', child: field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(label: 'Search albums or artists', child: field),
        const SizedBox(height: 10),
        CrButton(label: 'Search', onPressed: () => onSubmit(controller.text.trim()), large: true, expand: true),
      ],
    );
  }
}
