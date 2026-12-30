import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_failure.dart';
import 'package:vanep_mobile/core/places/place_suggestion.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class PlaceSelection {
  const PlaceSelection({required this.suggestion, required this.sessionToken});

  final PlaceSuggestion suggestion;

  final String sessionToken;
}

class VanepPlaceAutocompleteField extends StatefulWidget {
  const VanepPlaceAutocompleteField({
    required this.controller,
    required this.hint,
    required this.onSelected,
    required this.emptyLabel,
    required this.networkErrorLabel,
    required this.keyErrorLabel,
    required this.retryLabel,
    this.enabled = true,
    this.clearOnSelect = true,
    super.key,
  });

  final PlaceAutocompleteController controller;
  final String hint;
  final ValueChanged<PlaceSelection> onSelected;
  final String emptyLabel;
  final String networkErrorLabel;
  final String keyErrorLabel;
  final String retryLabel;
  final bool enabled;

  final bool clearOnSelect;

  @override
  State<VanepPlaceAutocompleteField> createState() =>
      VanepPlaceAutocompleteFieldState();
}

class VanepPlaceAutocompleteFieldState
    extends State<VanepPlaceAutocompleteField> {
  final TextEditingController textController = TextEditingController();

  List<PlaceSuggestion> suggestions = const [];
  PlaceAutocompleteFailure? failure;
  bool searched = false;

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  void onQueryChanged(String value) {
    widget.controller.search(value, applyResult);
  }

  void applyResult(
    Result<PlaceAutocompleteFailure, List<PlaceSuggestion>> result,
  ) {
    if (!mounted) return;
    setState(() {
      searched = textController.text.trim().isNotEmpty;
      failure = result.errorOrNull;
      suggestions = result.valueOrNull ?? const [];
    });
  }

  void selectSuggestion(PlaceSuggestion suggestion) {
    final sessionToken = widget.controller.handOverSelection();
    textController.text = widget.clearOnSelect ? '' : suggestion.primaryText;
    setState(() {
      suggestions = const [];
      searched = false;
      failure = null;
    });
    widget.onSelected(
      PlaceSelection(suggestion: suggestion, sessionToken: sessionToken),
    );
  }

  String? get failureLabel {
    return switch (failure) {
      PlaceAutocompleteFailure.rejectedKey => widget.keyErrorLabel,
      PlaceAutocompleteFailure.network ||
      PlaceAutocompleteFailure.unexpected => widget.networkErrorLabel,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final message = failureLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: textController,
          enabled: widget.enabled,
          onChanged: onQueryChanged,
          textInputAction: TextInputAction.search,
          style: context.typography.fieldValue.copyWith(
            color: context.palette.textPrimary,
            fontSize: 15,
          ),
          decoration: vanepInputDecoration(
            context,
            hintText: widget.hint,
            prefixIcon: Icons.search,
          ),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: context.typography.cardSubtitle.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onQueryChanged(textController.text),
                  child: Text(widget.retryLabel),
                ),
              ],
            ),
          ),
        if (message == null && searched && suggestions.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              widget.emptyLabel,
              style: context.typography.cardSubtitle,
            ),
          ),
        for (final suggestion in suggestions)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              suggestion.primaryText,
              style: context.typography.cardTitle,
            ),
            subtitle: suggestion.secondaryText.isEmpty
                ? null
                : Text(
                    suggestion.secondaryText,
                    style: context.typography.cardSubtitle,
                  ),
            onTap: () => selectSuggestion(suggestion),
          ),
      ],
    );
  }
}
