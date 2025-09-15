import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

part 'drafts_state.dart';

class DraftsCubit extends HydratedCubit<DraftsState> {
  DraftsCubit() : super(DraftsInitial());

  void saveDraft(int eventId, String draft) {
    if (draft.isEmpty) {
      emit(state.clearDraft(eventId));
    } else {
      emit(state.addDraft(eventId, draft));
    }
  }

  void clearDraft(int eventId) {
    emit(state.clearDraft(eventId));
  }

  @override
  DraftsState fromJson(Map<String, dynamic> json) => DraftsState(
      <int, String>{for (var e in json.entries) int.parse(e.key): e.value});

  @override
  Map<String, dynamic> toJson(DraftsState state) => <String, String>{
        for (var e in state.drafts.entries)
          if (e.value.isNotEmpty) e.key.toString(): e.value
      };
}
