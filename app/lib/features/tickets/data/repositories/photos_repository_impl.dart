import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/photo_attachment.dart';
import '../../domain/repositories/photos_repository.dart';
import '../datasources/photos_remote_datasource.dart';

class PhotosRepositoryImpl implements PhotosRepository {
  const PhotosRepositoryImpl(this._remote);
  final PhotosRemoteDataSource _remote;

  @override
  Future<Result<String>> upload(PhotoAttachment photo) =>
      guard<String>(() => _remote.upload(photo));
}
