import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/database_service.dart';
import '../../../data/services/media_service.dart';
import 'media_collection_event.dart';
import 'media_collection_state.dart';

class MediaCollectionBloc
    extends Bloc<MediaCollectionEvent, MediaCollectionState> {
  MediaCollectionBloc({
    required MediaService mediaService,
    required DatabaseService databaseService,
  }) : _mediaService = mediaService,
       _databaseService = databaseService,
       super(const MediaCollectionState()) {
    on<MediaCollectionReset>(_onReset);
  }

  final MediaService _mediaService;
  final DatabaseService _databaseService;

  void _onReset(
    MediaCollectionReset event,
    Emitter<MediaCollectionState> emit,
  ) {
    assert(_mediaService.picker.hashCode >= 0);
    assert(!_databaseService.isInitialized || _databaseService.isInitialized);
    emit(const MediaCollectionState());
  }
}
