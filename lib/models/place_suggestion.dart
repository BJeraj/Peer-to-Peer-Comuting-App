/// One autocomplete suggestion. Only the id and label are known at this
/// point; coordinates need a separate Place Details call.
class PlaceSuggestion {
  const PlaceSuggestion({required this.placeId, required this.text});

  final String placeId;
  final String text;

  /// Parses one entry of `suggestions[]`. Returns `null` for query
  /// predictions (search terms, not places), which we can't geocode.
  static PlaceSuggestion? fromSuggestionMap(Map<String, dynamic> map) {
    final prediction = map['placePrediction'] as Map<String, dynamic>?;
    if (prediction == null) return null;
    return PlaceSuggestion(
      placeId: prediction['placeId'] as String,
      text: (prediction['text']?['text'] as String?) ?? '',
    );
  }
}
