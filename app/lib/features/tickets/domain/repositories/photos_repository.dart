import '../../../../core/result/result.dart';
import '../entities/photo_attachment.dart';

/// Contrat : envoyer une photo et obtenir l'URL que l'API acceptera sur un ticket.
abstract interface class PhotosRepository {
  Future<Result<String>> upload(PhotoAttachment photo);
}
