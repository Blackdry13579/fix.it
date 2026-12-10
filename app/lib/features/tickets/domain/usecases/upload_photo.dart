import '../../../../core/result/result.dart';
import '../entities/photo_attachment.dart';
import '../repositories/photos_repository.dart';

class UploadPhoto {
  const UploadPhoto(this._repo);
  final PhotosRepository _repo;

  Future<Result<String>> call(PhotoAttachment photo) => _repo.upload(photo);
}
