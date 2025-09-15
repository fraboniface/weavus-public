part of 'media_bloc.dart';

sealed class MediaEvent extends Equatable {
  const MediaEvent();

  @override
  List<Object> get props => [];
}

final class MediaListenToGlobalSync extends MediaEvent {}

final class MediaListenToEventSync extends MediaEvent {}

final class MediaListenToNotifications extends MediaEvent {}
