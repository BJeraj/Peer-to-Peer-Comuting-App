import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../models/place_result.dart';
import '../models/place_suggestion.dart';
import '../services/places_service.dart';
import 'snackbars.dart';

/// Text field with Google Places autocomplete.
///
/// Suggestions are shown inline below the field (not in an overlay) which
/// keeps the widget simple and works inside scrolling forms.
class AddressSearchField extends StatefulWidget {
  const AddressSearchField({
    super.key,
    required this.label,
    required this.onSelected,
    this.onCleared,
    this.controller,
    this.bias,
    this.icon = Icons.place_outlined,
    this.trailing,
  });

  final String label;

  /// Called with the resolved address once the user picks a suggestion.
  final ValueChanged<PlaceResult> onSelected;

  /// Called when the user edits the text after a selection, so the parent
  /// can drop the now-stale coordinates.
  final VoidCallback? onCleared;

  /// Optional, so the parent can set the text (e.g. "Current location").
  final TextEditingController? controller;

  /// Results near this point rank higher (e.g. the user's position).
  final LatLng? bias;
  final IconData icon;
  final Widget? trailing;

  @override
  State<AddressSearchField> createState() => _AddressSearchFieldState();
}

class _AddressSearchFieldState extends State<AddressSearchField> {
  static const _debounce = Duration(milliseconds: 400);

  final _places = PlacesService();
  TextEditingController? _ownController;
  Timer? _debounceTimer;

  // A new token starts a new billing session (see PlacesService).
  String _sessionToken = PlacesService.newSessionToken();
  List<PlaceSuggestion> _suggestions = const [];
  bool _loading = false;
  bool _hasSelection = false;
  String? _error;

  // Incremented per request so a slow, outdated response can't overwrite
  // the suggestions for what the user has typed since.
  int _requestId = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _ownController?.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    if (_hasSelection) {
      _hasSelection = false;
      widget.onCleared?.call();
    }
    _debounceTimer?.cancel();
    if (text.trim().length < 3) {
      _requestId++;
      setState(() {
        _suggestions = const [];
        _loading = false;
        _error = null;
      });
      return;
    }
    _debounceTimer = Timer(_debounce, () => _search(text));
  }

  Future<void> _search(String text) async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await _places.autocomplete(
        text,
        sessionToken: _sessionToken,
        bias: widget.bias,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() => _suggestions = results);
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _suggestions = const [];
        _error = readableError(e);
      });
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _select(PlaceSuggestion suggestion) async {
    final requestId = ++_requestId;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _suggestions = const [];
      _controller.text = suggestion.text;
    });
    try {
      final place = await _places.details(
        suggestion.placeId,
        sessionToken: _sessionToken,
      );
      if (!mounted || requestId != _requestId) return;
      _hasSelection = true;
      widget.onSelected(place);
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = readableError(e));
    } finally {
      // The details call closed this session; the next search starts anew.
      _sessionToken = PlacesService.newSessionToken();
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: widget.label,
            prefixIcon: Icon(widget.icon),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : widget.trailing,
            errorText: _error,
            errorMaxLines: 4,
          ),
        ),
        if (_suggestions.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final s in _suggestions)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(s.text, style: theme.textTheme.bodyMedium),
                    onTap: () => _select(s),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
