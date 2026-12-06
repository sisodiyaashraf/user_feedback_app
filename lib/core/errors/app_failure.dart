import 'package:equatable/equatable.dart';

class AppFailure extends Equatable {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

enum MediaFailureKind {
  permissionDenied,
  permanentlyDenied,
  copyFailed,
  fileTooLarge,
  unknown,
}

class MediaFailure extends AppFailure {
  const MediaFailure(
    super.message, {
    required this.kind,
    super.code,
  });

  final MediaFailureKind kind;

  factory MediaFailure.permissionDenied({bool isCamera = false}) => MediaFailure(
    isCamera
        ? 'Camera permission was denied. Please allow Camera access and try again.'
        : 'Photo library permission was denied. Please allow media access and try again.',
    kind: MediaFailureKind.permissionDenied,
    code: isCamera ? 'camera_access_denied' : 'photo_access_denied',
  );

  factory MediaFailure.permanentlyDenied({bool isCamera = false}) => MediaFailure(
    isCamera
        ? 'Camera permission is permanently denied. Enable Camera access in App Settings.'
        : 'Media permission is permanently denied. Enable access in App Settings.',
    kind: MediaFailureKind.permanentlyDenied,
    code: 'permanently_denied',
  );

  factory MediaFailure.copyFailed([String? detail]) => MediaFailure(
    detail ?? 'Could not copy the selected media into app storage.',
    kind: MediaFailureKind.copyFailed,
    code: 'copy_failed',
  );

  factory MediaFailure.fileTooLarge({int maxMb = 200}) => MediaFailure(
    'Selected file exceeds the ${maxMb}MB limit.',
    kind: MediaFailureKind.fileTooLarge,
    code: 'file_too_large',
  );

  @override
  List<Object?> get props => [message, code, kind];
}
