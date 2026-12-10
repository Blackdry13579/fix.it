import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SettingsState extends Equatable {
  const SettingsState({this.seenOnboarding = false, this.language = 'fr'});
  final bool seenOnboarding;
  final String language;

  String t(String text) => language == 'en' ? (_english[text] ?? text) : text;

  SettingsState copyWith({bool? seenOnboarding, String? language}) =>
      SettingsState(
        seenOnboarding: seenOnboarding ?? this.seenOnboarding,
        language: language ?? this.language,
      );
  @override
  List<Object?> get props => [seenOnboarding, language];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit([this._preferences])
    : super(
        SettingsState(
          language: _preferences?.getString('language') == 'en' ? 'en' : 'fr',
        ),
      );
  final SharedPreferences? _preferences;
  void markOnboardingSeen() => emit(state.copyWith(seenOnboarding: true));
  Future<void> setLanguage(String language) async {
    if (language != 'fr' && language != 'en') return;
    await _preferences?.setString('language', language);
    emit(state.copyWith(language: language));
  }
}

const _english = <String, String>{
  'Filtres': 'Filters',
  'Mes interventions': 'My interventions',
  'Charge actuelle': 'Current workload',
  'actives': 'active',
  'clôturées': 'closed',
  'Actives': 'Active',
  'Bloquées': 'Blocked',
  'Clôturées': 'Closed',
  'Occupé': 'Busy',
  'Disponible': 'Available',
  'Aucune intervention': 'No interventions',
  'Vos prochaines interventions apparaîtront ici.':
      'Your upcoming interventions will appear here.',
  'Filtrer les interventions': 'Filter interventions',
  'Missions actives': 'Active jobs',
  'Missions bloquées': 'Blocked jobs',
  'Missions clôturées': 'Closed jobs',
  'Interventions clôturées': 'Closed interventions',
  'Vos interventions clôturées apparaîtront ici.':
      'Your closed interventions will appear here.',
  'Bloquée': 'Blocked',
  'Urgent': 'Urgent',
  'Moyen': 'Medium',
  'Faible': 'Low',
  'Période': 'Period',
  'Choisir la période': 'Choose period',
  'Aujourd’hui': 'Today',
  'Cette semaine': 'This week',
  'Ce mois': 'This month',
  'Cette année': 'This year',
  'Toutes les dates': 'All dates',
  'Période personnalisée': 'Custom dates',
  'Tous les utilisateurs': 'All users',
  'Responsables': 'Managers',
  'Demandeurs': 'Reporters',
  'Responsable': 'Manager',
  'Demandeur': 'Reporter',
  'Ajouter un utilisateur': 'Add a user',
  'Désactiver le compte ?': 'Deactivate account?',
  'Le compte ne pourra plus se connecter. Les signalements seront conservés.':
      'The account will no longer be able to sign in. Reports will be preserved.',
  'Désactiver': 'Deactivate',
  'Aucun compte trouvé': 'No account found',
  'Essayez une autre recherche ou un autre filtre.':
      'Try another search or filter.',
  'compte': 'account',
  'comptes': 'accounts',
  'Accueil': 'Home',
  'Interventions': 'Interventions',
  'Historique': 'History',
  'Signalements': 'Reports',
  'Comptes': 'Accounts',
  'Nouveau signalement': 'New report',
  'Rapide': 'Quick',
  'Une panne sur\nle campus ?': 'A problem on\ncampus?',
  'Position et panne, c’est envoyé en 1 minute.':
      'Location and problem, sent in one minute.',
  'Signaler une panne': 'Report a problem',
  'Vue d’ensemble': 'Overview',
  'Voir plus': 'See more',
  'À affecter': 'To assign',
  'Blocages': 'Blocked',
  'Affecter panne': 'Assign issue',
  'Technicien': 'Technician',
  'Utilisateurs': 'Users',
  'Blocages à traiter': 'Issues blocked',
  'Voir toutes les interventions': 'See all interventions',
  'Voir tout': 'See all',
  'Aucun signalement trouvé': 'No reports found',
  'Aucun nouveau signalement': 'No new reports',
  'Données enregistrées hors ligne': 'Saved offline data',
  'Espace Manager': 'Manager area',
  'Espace Administrateur': 'Admin area',
  'Gestion du campus': 'Campus management',
  'GESTION DU CAMPUS': 'CAMPUS MANAGEMENT',
  'Gestion des utilisateurs': 'User management',
  'Lieux et salles': 'Places and rooms',
  'Catégories de pannes': 'Issue categories',
  'Statistiques': 'Statistics',
  'Techniciens': 'Technicians',
  'Impossible de charger les techniciens. Réessayer':
      'Unable to load technicians. Retry',
  'Profil': 'Profile',
  'MON COMPTE': 'MY ACCOUNT',
  'Modifier mes informations': 'Edit my information',
  'Notifications': 'Notifications',
  'Tout lire': 'Mark all as read',
  'Tout est à jour': 'You’re all caught up',
  'Vous n’avez aucune notification.': 'You have no notifications.',
  'Impossible de charger vos notifications.':
      'Unable to load your notifications.',
  'Pas de connexion': 'No connection',
  'Réessayer': 'Try again',
  'Changer de langue': 'Change language',
  'Politique de confidentialité': 'Privacy policy',
  'Se déconnecter': 'Sign out',
  'Se déconnecter ?': 'Sign out?',
  'Voulez-vous vraiment vous déconnecter ?':
      'Are you sure you want to sign out?',
  'Annuler': 'Cancel',
  'Enregistrer': 'Save',
  'Nom complet': 'Full name',
  'Adresse e-mail': 'Email address',
  'Nouveau mot de passe': 'New password',
  'Laisser vide pour conserver le mot de passe actuel.':
      'Leave empty to keep your current password.',
  'Activité': 'Activity',
  'Rechercher...': 'Search...',
  'Tous les signalements': 'All reports',
  'Nouveaux signalements': 'New reports',
  'Signalements affectés': 'Assigned reports',
  'Signalements en cours': 'Reports in progress',
  'Signalements clôturés': 'Closed reports',
  'Mes signalements': 'My reports',
  'Tous': 'All',
  'Nouveau': 'New',
  'Affecté': 'Assigned',
  'En cours': 'In progress',
  'Clôturé': 'Closed',
  'Toutes les catégories': 'All categories',
  'Filtrer les signalements': 'Filter reports',
  'résultat': 'result',
  'résultats': 'results',
  'Aucun signalement': 'No reports',
  'Aucun résultat avec ces filtres.': 'No results with these filters.',
  'Créer un signalement': 'Create a report',
  'Au campus': 'On campus',
  'Signalement Public': 'Public reports',
  'Récents': 'Recent',
  'Clôturés': 'Closed',
  'Rien pour le moment': 'Nothing for now',
  'Aucun signalement ne correspond.': 'No matching reports.',
};
