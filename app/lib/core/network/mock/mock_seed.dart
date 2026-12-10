import 'mock_models.dart';

/// Données de démonstration : les mêmes que la maquette HTML.
class MockSeed {
  const MockSeed({
    required this.users,
    required this.places,
    required this.categories,
    required this.tickets,
    required this.notifications,
  });

  final List<MUser> users;
  final List<MPlace> places;
  final List<MCategory> categories;
  final List<MTicket> tickets;
  final List<MNotif> notifications;
}

const _pw = 'motdepasse';

MockSeed buildSeed() {
  final now = DateTime.now();
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

  final users = <MUser>[
    MUser(
      id: 'u_aminata',
      name: 'Aminata Ouédraogo',
      email: 'aminata.ouedraogo@campus.bf',
      password: _pw,
      role: 'reporter',
    ),
    MUser(
      id: 'u_paul',
      name: 'Paul Zongo',
      email: 'paul.zongo@campus.bf',
      password: _pw,
      role: 'reporter',
    ),
    MUser(
      id: 'u_kevin',
      name: 'Kevin Tapsoba',
      email: 'kevin.tapsoba@campus.bf',
      password: _pw,
      role: 'reporter',
    ),
    MUser(
      id: 'u_awa',
      name: 'Awa Kaboré',
      email: 'awa.kabore@campus.bf',
      password: _pw,
      role: 'reporter',
    ),
    MUser(
      id: 'u_prof',
      name: 'Prof. Ilboudo',
      email: 'prof.ilboudo@campus.bf',
      password: _pw,
      role: 'reporter',
    ),
    MUser(
      id: 'u_issouf',
      name: 'Issouf Kaboré',
      email: 'issouf.kabore@campus.bf',
      password: _pw,
      role: 'technician',
      specialties: ['Électricité', 'Portes'],
      since: 'mars 2025',
    ),
    MUser(
      id: 'u_mariam',
      name: 'Mariam Sawadogo',
      email: 'mariam.sawadogo@campus.bf',
      password: _pw,
      role: 'technician',
      specialties: ['Eau et plomberie'],
      since: 'janv. 2024',
    ),
    MUser(
      id: 'u_harouna',
      name: 'Harouna Zongo',
      email: 'harouna.zongo@campus.bf',
      password: _pw,
      role: 'technician',
      specialties: ['Matériel', 'Général'],
      since: 'sept. 2024',
    ),
    MUser(
      id: 'u_fatoumata',
      name: 'Fatoumata Compaoré',
      email: 'fatoumata.compaore@campus.bf',
      password: _pw,
      role: 'technician',
      specialties: ['Internet', 'Matériel'],
      since: 'juin 2025',
    ),
    MUser(
      id: 'u_salif',
      name: 'Dr. Salif Traoré',
      email: 'salif.traore@campus.bf',
      password: _pw,
      role: 'manager',
    ),
  ];

  MPlace place(String id, String name, String kind, List<List<String>> rooms) =>
      MPlace(
        id: id,
        name: name,
        kind: kind,
        rooms: [
          for (var i = 0; i < rooms.length; i++)
            MRoom(id: '${id}_r$i', name: rooms[i][0], kind: rooms[i][1]),
        ],
      );

  final places = <MPlace>[
    place('p_a', 'Bloc A', 'Bâtiment', [
      ['Salle 1', 'Salle de cours'],
      ['Salle 2', 'Salle de cours'],
      ['Salle 3', 'Salle de cours'],
      ['Couloir 1er étage', 'Couloir'],
      ['Toilettes 2e étage', 'Toilettes'],
    ]),
    place('p_b', 'Bloc B', 'Bâtiment', [
      ['Salle 7', 'Salle de cours'],
      ['Salle 9', 'Salle de cours'],
      ['Salle 12', 'Salle de cours'],
      ['Labo info', 'Laboratoire'],
      ['Labo chimie', 'Laboratoire'],
    ]),
    place('p_lib', 'Bibliothèque', 'Bibliothèque', [
      ['Salle de lecture', 'Salle de cours'],
      ['Accueil', 'Bureau'],
      ['Salle des postes', 'Bureau'],
    ]),
    place('p_res', 'Résidence', 'Résidence', [
      ['Chambre 114', 'Autre'],
      ['Toilettes RDC', 'Toilettes'],
      ['Toilettes 1er étage', 'Toilettes'],
      ['Couloir RDC', 'Couloir'],
    ]),
    place('p_resto', 'Restaurant U', 'Restaurant', [
      ['Entrée principale', 'Autre'],
      ['Cuisine', 'Autre'],
      ['Salle à manger', 'Salle de cours'],
    ]),
  ];

  final categories = <MCategory>[
    MCategory(
      id: 'cat_elec',
      name: 'Électricité',
      icon: 'zap',
      art: 'electricity',
    ),
    MCategory(
      id: 'cat_eau',
      name: 'Eau et plomberie',
      icon: 'droplet',
      art: 'water',
    ),
    MCategory(
      id: 'cat_mat',
      name: 'Matériel',
      icon: 'monitor',
      art: 'equipment',
    ),
    MCategory(
      id: 'cat_clim',
      name: 'Climatisation',
      icon: 'snow',
      art: 'aircon',
    ),
    MCategory(
      id: 'cat_porte',
      name: 'Portes et fenêtres',
      icon: 'door',
      art: 'doors',
    ),
    MCategory(id: 'cat_net', name: 'Internet', icon: 'wifi', art: 'internet'),
    MCategory(
      id: 'cat_other',
      name: 'Autre',
      icon: 'info',
      art: 'generic',
      isOther: true,
    ),
  ];

  var cid = 0;
  MComment c(
    String uid,
    String name,
    String role,
    String text,
    int minutesAgo,
  ) => MComment(
    id: 'seed_c${cid++}',
    authorId: uid,
    authorName: name,
    authorRole: role,
    text: text,
    at: ago(minutesAgo),
  );

  MTicket t(
    int n,
    String title,
    String cat,
    String place,
    String room,
    String prio,
    String status,
    String reporter,
    String? tech,
    int minutesAgo,
    String desc, {
    bool pub = true,
    int dups = 0,
    bool gps = false,
    List<MComment>? comments,
    MBlock? block,
  }) {
    final created = ago(minutesAgo);
    return MTicket(
      id: 't$n',
      number: n,
      title: title,
      description: desc,
      categoryId: cat,
      placeId: place,
      room: room,
      priority: prio,
      status: status,
      reporterId: reporter,
      technicianId: tech,
      createdAt: created,
      isPublic: pub,
      duplicates: dups,
      lat: gps ? 12.3714 : null,
      lng: gps ? -1.5197 : null,
      closedAt: status == 'closed'
          ? created.add(const Duration(days: 2))
          : null,
      comments: comments,
      block: block,
    );
  }

  final tickets = <MTicket>[
    t(
      1054,
      'Lumière du couloir qui grésille',
      'cat_elec',
      'p_a',
      'Couloir 1er étage',
      'low',
      'new',
      'u_paul',
      null,
      40,
      'La lampe grésille depuis ce matin et s’éteint par moments.',
      gps: true,
    ),
    t(
      1053,
      'Interrupteur cassé à l’entrée',
      'cat_elec',
      'p_a',
      'Salle 3',
      'medium',
      'in_progress',
      'u_kevin',
      'u_issouf',
      70,
      'L’interrupteur reste enfoncé, la salle ne s’allume plus.',
      gps: true,
      comments: [
        c(
          'u_issouf',
          'Issouf Kaboré',
          'technician',
          'Je remplace l’interrupteur, j’ai la pièce.',
          40,
        ),
      ],
    ),
    t(
      1052,
      'Robinet qui goutte',
      'cat_eau',
      'p_a',
      'Toilettes 2e étage',
      'low',
      'new',
      'u_kevin',
      null,
      100,
      'Le robinet goutte sans arrêt depuis hier.',
    ),
    t(
      1051,
      'Lampe grillée dans le couloir',
      'cat_elec',
      'p_a',
      'Couloir 1er étage',
      'medium',
      'new',
      'u_aminata',
      null,
      130,
      'Deux lampes sont éteintes. Le couloir est très sombre le soir.',
      gps: true,
      dups: 2,
    ),
    t(
      1050,
      'Fenêtre cassée',
      'cat_porte',
      'p_b',
      'Salle 7',
      'medium',
      'new',
      'u_awa',
      null,
      160,
      'Une vitre est fissurée, le vent entre en classe.',
    ),
    t(
      1049,
      'Fuite d’eau sous le lavabo',
      'cat_eau',
      'p_res',
      'Toilettes RDC',
      'urgent',
      'in_progress',
      'u_aminata',
      'u_mariam',
      1560,
      'L’eau coule sur le sol et le couloir devient glissant.',
      gps: true,
      dups: 4,
      comments: [
        c(
          'u_aminata',
          'Aminata Ouédraogo',
          'reporter',
          'La fuite continue, merci de venir vite.',
          1540,
        ),
        c(
          'u_mariam',
          'Mariam Sawadogo',
          'technician',
          'Je suis sur place. Il faut changer le joint.',
          20,
        ),
      ],
    ),
    t(
      1046,
      'Projecteur qui ne s’allume pas',
      'cat_mat',
      'p_b',
      'Salle 12',
      'medium',
      'assigned',
      'u_prof',
      'u_harouna',
      1700,
      'Le voyant reste rouge. Cours de 14 h menacé.',
    ),
    t(
      1045,
      'Prise électrique hors service',
      'cat_elec',
      'p_b',
      'Salle 9',
      'medium',
      'assigned',
      'u_kevin',
      'u_harouna',
      1740,
      'Aucune prise ne fonctionne dans le fond de la salle.',
    ),
    t(
      1044,
      'Climatisation en panne',
      'cat_clim',
      'p_lib',
      'Salle de lecture',
      'urgent',
      'assigned',
      'u_aminata',
      'u_issouf',
      1800,
      'Il fait très chaud, les étudiants quittent la salle.',
      gps: true,
      dups: 6,
      comments: [
        c(
          'u_salif',
          'Dr. Salif Traoré',
          'manager',
          'Issouf passe cet après-midi, il apporte une pièce de rechange.',
          180,
        ),
      ],
    ),
    t(
      1043,
      'Imprimante en panne',
      'cat_mat',
      'p_lib',
      'Accueil',
      'medium',
      'in_progress',
      'u_awa',
      'u_harouna',
      1860,
      'L’imprimante affiche une erreur de papier bloqué.',
    ),
    t(
      1040,
      'Porte qui ne ferme plus',
      'cat_porte',
      'p_resto',
      'Entrée principale',
      'low',
      'closed',
      'u_awa',
      'u_issouf',
      6 * 1440,
      'La serrure bloque et la porte reste ouverte la nuit.',
    ),
    t(
      1037,
      'Wi‑Fi coupé au laboratoire',
      'cat_net',
      'p_b',
      'Labo info',
      'urgent',
      'in_progress',
      'u_prof',
      'u_fatoumata',
      7 * 1440,
      'Plus d’internet dans tout le labo depuis 2 jours.',
      gps: true,
      dups: 3,
      block: MBlock(
        reason: 'missing_material',
        note: 'Le routeur du labo est grillé, il en faut un nouveau.',
        thread: [
          c(
            'u_fatoumata',
            'Fatoumata Compaoré',
            'technician',
            'Il me faut un nouveau routeur pour continuer.',
            120,
          ),
          c(
            'u_salif',
            'Dr. Salif Traoré',
            'manager',
            'Je commande un routeur, je te confirme demain matin.',
            60,
          ),
        ],
      ),
    ),
    t(
      1031,
      'Prise électrique arrachée',
      'cat_elec',
      'p_res',
      'Chambre 114',
      'medium',
      'closed',
      'u_aminata',
      'u_issouf',
      12 * 1440,
      'La prise pend du mur et fait des étincelles.',
      pub: false,
    ),
    t(
      1028,
      'Chasse d’eau cassée',
      'cat_eau',
      'p_res',
      'Toilettes 1er étage',
      'medium',
      'closed',
      'u_aminata',
      'u_mariam',
      13 * 1440,
      'La chasse d’eau ne se remplit plus.',
    ),
    t(
      1026,
      'Néon cassé au labo',
      'cat_elec',
      'p_b',
      'Labo chimie',
      'low',
      'closed',
      'u_paul',
      'u_issouf',
      16 * 1440,
      'Un néon est tombé du plafond.',
    ),
  ];

  // Historique de chaque panne (visible seulement par le technicien et le responsable).
  String nameOf(String id) => users.firstWhere((u) => u.id == id).name;
  for (final tk in tickets) {
    tk.log.add(
      MLog(
        kind: 'new',
        text: 'Signalement envoyé',
        who: nameOf(tk.reporterId),
        at: tk.createdAt,
      ),
    );
    if (tk.technicianId != null) {
      tk.log.add(
        MLog(
          kind: 'assigned',
          text: 'Affecté à ${nameOf(tk.technicianId!)}',
          who: 'Dr. Salif Traoré',
          at: tk.createdAt.add(const Duration(hours: 1)),
        ),
      );
    }
    if (tk.status == 'in_progress' || tk.status == 'closed') {
      tk.log.add(
        MLog(
          kind: 'in_progress',
          text: 'Intervention démarrée',
          who: nameOf(tk.technicianId!),
          at: tk.createdAt.add(const Duration(hours: 3)),
        ),
      );
    }
    if (tk.status == 'closed') {
      tk.log.add(
        MLog(
          kind: 'closed',
          text: 'Intervention clôturée',
          who: nameOf(tk.technicianId!),
          at: tk.closedAt!,
        ),
      );
    }
    if (tk.block != null) {
      tk.log.add(
        MLog(
          kind: 'blocked',
          text: 'Blocage signalé : Matériel manquant',
          who: nameOf(tk.technicianId!),
          at: ago(120),
        ),
      );
    }
  }

  final notifications = <MNotif>[
    MNotif(
      id: 'n1',
      userId: 'u_aminata',
      icon: 'wrench',
      text: 'FX-1049 est en cours : l’intervention a commencé',
      at: ago(20),
      ticketId: 't1049',
    ),
    MNotif(
      id: 'n2',
      userId: 'u_aminata',
      icon: 'users',
      text: 'FX-1044 a été pris en charge',
      at: ago(180),
      ticketId: 't1044',
    ),
    MNotif(
      id: 'n3',
      userId: 'u_aminata',
      icon: 'check',
      text: 'FX-1031 est clôturé',
      at: ago(5760),
      unread: false,
      ticketId: 't1031',
    ),
    MNotif(
      id: 'n4',
      userId: 'u_issouf',
      icon: 'alert',
      text: 'Intervention urgente affectée : FX-1044 Climatisation en panne',
      at: ago(10),
      ticketId: 't1044',
    ),
    MNotif(
      id: 'n5',
      userId: 'u_issouf',
      icon: 'msg',
      text: 'Nouveau message sur FX-1053 : Interrupteur cassé',
      at: ago(60),
      unread: false,
      ticketId: 't1053',
    ),
    MNotif(
      id: 'n6',
      userId: 'u_salif',
      icon: 'alert',
      text: 'Blocage sur FX-1037 : Matériel manquant (Fatoumata Compaoré)',
      at: ago(5),
      ticketId: 't1037',
    ),
    MNotif(
      id: 'n7',
      userId: 'u_salif',
      icon: 'list',
      text: 'Nouvelle panne reçue : FX-1054 Lumière du couloir qui grésille',
      at: ago(30),
      ticketId: 't1054',
    ),
    MNotif(
      id: 'n8',
      userId: 'u_salif',
      icon: 'check',
      text: 'FX-1040 a été clôturé par Issouf Kaboré',
      at: ago(1440),
      unread: false,
      ticketId: 't1040',
    ),
  ];

  return MockSeed(
    users: users,
    places: places,
    categories: categories,
    tickets: tickets,
    notifications: notifications,
  );
}
