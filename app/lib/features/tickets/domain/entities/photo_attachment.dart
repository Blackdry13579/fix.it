import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Une photo choisie sur le téléphone, en attente ou déjà envoyée.
///
/// Le domaine ne connaît ni `XFile` (image_picker) ni Dio : seulement des
/// octets et le type MIME, ce qui reste testable sans plugin.
class PhotoAttachment extends Equatable {
  const PhotoAttachment({
    required this.bytes,
    required this.name,
    required this.mime,
    this.url = '',
    this.uploading = false,
  });

  final Uint8List bytes;
  final String name;
  final String mime;

  /// URL renvoyée par l'API une fois l'upload terminé (vide tant qu'il est en cours).
  final String url;
  final bool uploading;

  bool get isUploaded => url.isNotEmpty && !uploading;

  PhotoAttachment copyWith({String? url, bool? uploading}) => PhotoAttachment(
    bytes: bytes,
    name: name,
    mime: mime,
    url: url ?? this.url,
    uploading: uploading ?? this.uploading,
  );

  /// Les octets ne sont pas comparés : deux photos différentes avec le même
  /// nom et la même URL sont équivalentes pour l'état du bloc.
  @override
  List<Object?> get props => [name, mime, url, uploading];
}
