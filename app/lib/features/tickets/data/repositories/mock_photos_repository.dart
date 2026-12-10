import '../../../../core/result/result.dart';
import '../../domain/entities/photo_attachment.dart';
import '../../domain/repositories/photos_repository.dart';

/// Mode démonstration en mémoire : aucune photo n'est envoyée au serveur.
class MockPhotosRepository implements PhotosRepository {
  const MockPhotosRepository();

  @override
  Future<Result<String>> upload(PhotoAttachment photo) async =>
      Ok('mock://photo/${Uri.encodeComponent(photo.name)}');
}
