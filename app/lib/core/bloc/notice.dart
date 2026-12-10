import 'package:equatable/equatable.dart';

/// Petit message à montrer à l'écran (toast). Le compteur [id] rend chaque message unique,
/// donc le même texte deux fois de suite est bien affiché deux fois.
class Notice extends Equatable {
  const Notice(this.text, this.id, {this.isError = false});

  final String text;
  final int id;
  final bool isError;

  @override
  List<Object?> get props => [text, id, isError];
}

/// Fabrique de [Notice] avec compteur automatique.
class NoticeCounter {
  int _n = 0;
  Notice make(String text, {bool isError = false}) =>
      Notice(text, ++_n, isError: isError);
}
