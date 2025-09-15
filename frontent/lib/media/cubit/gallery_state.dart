part of 'gallery_cubit.dart';

class GalleryState extends Equatable {
  const GalleryState(
      {this.mediaId,
      this.downloadProgress,
      this.showGallery = true,
      this.showChat = false});
  final int? mediaId;
  final double? downloadProgress;
  final bool showGallery;
  final bool showChat;

  @override
  List<Object?> get props => [mediaId, downloadProgress, showGallery, showChat];
}

final class GalleryInitial extends GalleryState {}

final class MediaUploadPreparing extends GalleryState {}

final class MediaUploadProgress extends GalleryState {}

final class MediaUploadComplete extends GalleryState {}

final class MediaUploadFailed extends GalleryState {}

final class MediaInvalidFileType extends GalleryState {}

final class MediaVideoTooLong extends GalleryState {}

final class MediaDeleted extends GalleryState {
  const MediaDeleted({super.mediaId});
}

final class MediaDeleteFailed extends GalleryState {
  const MediaDeleteFailed({super.mediaId});
}

final class MediaDownloadProgress extends GalleryState {
  const MediaDownloadProgress({super.mediaId, super.downloadProgress});
}

final class MediaDownloadComplete extends GalleryState {
  const MediaDownloadComplete({super.mediaId});
}

final class MediaDownloadError extends GalleryState {
  const MediaDownloadError({super.mediaId});
}
