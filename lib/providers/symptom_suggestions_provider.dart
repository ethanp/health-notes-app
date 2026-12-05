import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:health/services/symptom_suggestions_service.dart';
import 'package:health/providers/health_notes_provider.dart';

part 'symptom_suggestions_provider.g.dart';

@riverpod
Future<List<SymptomSuggestion>> symptomSuggestions(Ref ref) async {
  final notes = await ref.watch(healthNotesProvider.future);

  return SymptomSuggestionsService.getRecentSymptomSuggestions(notes);
}
