part of 'drafts_cubit.dart';

class DraftsState extends Equatable {
  const DraftsState([this.drafts = const {}]);

  /// Map eventId -> draft text for unsent messages
  final Map<int, String> drafts;

  DraftsState addDraft(int eventId, String draft) =>
      DraftsState(Map.of(drafts)..[eventId] = draft);

  DraftsState clearDraft(int eventId) =>
      DraftsState(Map.of(drafts)..remove(eventId));

  @override
  List<Object> get props => [drafts];
}

final class DraftsInitial extends DraftsState {}
