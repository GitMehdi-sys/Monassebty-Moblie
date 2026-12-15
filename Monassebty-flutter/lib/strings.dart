import 'city_names.dart';

String language = 'en';

String tr(String key, [List<Object> values = const []]) {
  final pair = _translations[key] ?? cityNames[key];
  var text = pair == null
      ? key
      : switch (language) {
          'fr' => pair.$1,
          'ar' => pair.$2,
          _ => key,
        };
  for (int i = 0; i < values.length; i++) {
    text = text.replaceAll('{$i}', values[i].toString());
  }
  return text;
}

const Map<String, (String, String)> _translations = {
  'Use at most 200 characters.': (
    'Limite de 200 caractères.',
    'الحد الأقصى 200 حرف.',
  ),
  'Explore': ('Explorer', 'اكتشف'),
  'Saved': ('Favoris', 'المفضلة'),
  'My wedding': ('Mon mariage', 'زفافي'),
  'Profile': ('Profil', 'حسابي'),
  'Back': ('Retour', 'رجوع'),
  'Close': ('Fermer', 'إغلاق'),
  'Cancel': ('Annuler', 'إلغاء'),
  'Save': ('Enregistrer', 'حفظ'),
  'Done': ('Terminé', 'تم'),
  'Choose a city': ('Choisir une ville', 'اختر مدينة'),
  'Search cities': ('Rechercher une ville', 'ابحث عن مدينة'),
  'No matching cities': ('Aucune ville trouvée', 'لم يتم العثور على مدينة'),
  'Search': ('Rechercher', 'بحث'),
  'Search venues': ('Rechercher un lieu', 'ابحث عن قاعة'),
  'Venue name or area': ('Nom ou quartier', 'اسم القاعة أو الحي'),
  'Find your wedding team': ('Votre équipe de mariage', 'اختر فريق زفافك'),
  'Venues and vendors for your day.': (
    'Lieux et prestataires pour votre mariage.',
    'قاعات ومقدمو خدمات لزفافك.',
  ),
  'What are you looking for?': ('Que cherchez-vous ?', 'عمّ تبحث؟'),
  'Any date': ('Toutes les dates', 'أي تاريخ'),
  'Filters': ('Filtres', 'عوامل التصفية'),
  'Wedding venues in {0}': ('Lieux de mariage à {0}', 'قاعات الزفاف في {0}'),
  'Find your venue': ('Trouver un lieu', 'اختر قاعتك'),
  'Browse venues': ('Voir les lieux', 'تصفح القاعات'),
  'Browse by category': ('Par catégorie', 'تصفح حسب الفئة'),
  'Venues': ('Lieux', 'القاعات'),
  'Catering': ('Traiteur', 'التموين'),
  'Photography': ('Photographie', 'التصوير'),
  'Flowers': ('Fleurs', 'الزهور'),
  'Menus and service': ('Menus et service', 'القوائم والخدمة'),
  'Photo and video': ('Photo et vidéo', 'الصور والفيديو'),
  'Bouquets and décor': ('Bouquets et décoration', 'الباقات والديكور'),
  'Featured venues': ('Lieux en vedette', 'قاعات مميزة'),
  'View all': ('Tout voir', 'عرض الكل'),
  'No venues available yet.': (
    'Aucun lieu disponible pour le moment.',
    'لا توجد قاعات متاحة حالياً.',
  ),
  'Wedding venues': ('Lieux de mariage', 'قاعات الزفاف'),
  '1 venue in {1}': ('1 lieu à {1}', 'قاعة واحدة في {1}'),
  '{0} venues in {1}': ('{0} lieux à {1}', 'القاعات في {1} ({0})'),
  'Guests': ('Invités', 'الضيوف'),
  '{0} guests': ('{0} invités', 'عدد الضيوف {0}'),
  'Only dates published by vendors are shown.': (
    'Seules les disponibilités publiées sont affichées.',
    'نعرض فقط المواعيد التي نشرها أصحاب القاعات.',
  ),
  'Offline calendar. Dates will be checked before delivery.': (
    'Calendrier hors ligne. La date sera vérifiée avant envoi.',
    'التقويم غير متصل. سنتحقق من التاريخ قبل الإرسال.',
  ),
  'No matching venues': ('Aucun résultat', 'لا توجد قاعات مطابقة'),
  'Try another search or adjust your filters.': (
    'Modifiez la recherche ou les filtres.',
    'جرّب بحثاً آخر أو غيّر عوامل التصفية.',
  ),
  'Clear filters': ('Effacer les filtres', 'مسح عوامل التصفية'),
  'Saved venues': ('Lieux favoris', 'القاعات المفضلة'),
  'Keep your favourites together as you compare.': (
    'Comparez vos lieux favoris.',
    'قارن بين قاعاتك المفضلة.',
  ),
  'No saved venues yet': ('Aucun favori', 'لم تحفظ أي قاعة بعد'),
  'Still looking?': ('Vous cherchez encore ?', 'هل ما زلت تبحث؟'),
  'Explore more venues around {0}.': (
    'Voir plus de lieux à {0}.',
    'اكتشف المزيد من القاعات في {0}.',
  ),
  'No listings for {0} yet.': (
    'Aucune offre pour {0}.',
    'لا توجد عروض في فئة {0} حالياً.',
  ),
  'Wedding vendors': ('Prestataires', 'مقدمو خدمات الزفاف'),
  'Find the people who bring your day together.': (
    'Trouvez les professionnels de votre mariage.',
    'ابحث عن فريق تنظيم زفافك.',
  ),
  'All': ('Tous', 'الكل'),
  'Services': ('Services', 'الخدمات'),
  '1 service': ('1 service', 'خدمة واحدة'),
  'Service details': ('Détails du service', 'تفاصيل الخدمة'),
  'About': ('À propos', 'حول الخدمة'),
  'Show service photo {0}': ('Voir la photo {0}', 'عرض الصورة {0}'),
  'Remove {0} from saved services': (
    'Retirer {0} des favoris',
    'إزالة {0} من المفضلة',
  ),
  'Add to wedding plan': ('Ajouter au plan de mariage', 'أضف إلى خطة الزفاف'),
  'Saved in wedding plan': ('Ajouté au plan de mariage', 'محفوظ في خطة الزفاف'),
  'Added to your wedding plan.': (
    'Ajouté à votre plan de mariage.',
    'تمت الإضافة إلى خطة زفافك.',
  ),
  'No matching services': (
    'Aucun service correspondant',
    'لا توجد خدمات مطابقة',
  ),
  'Try showing all cities or another category.': (
    'Essayez toutes les villes ou une autre catégorie.',
    'جرّب عرض كل المدن أو فئة أخرى.',
  ),
  'All cities': ('Toutes les villes', 'كل المدن'),
  'Your city': ('Votre ville', 'مدينتك'),
  'View details': ('Voir les détails', 'عرض التفاصيل'),
  '{0} categories': ('{0} catégories', '{0} فئات'),
  '{0} services': ('{0} services', '{0} خدمات'),
  'Traditional banquet': ('Banquet traditionnel', 'وليمة تقليدية'),
  'Royal reception dining': ('Réception royale', 'ضيافة ملكية'),
  'Garden & riad menus': ('Menus jardin & riad', 'قوائم الحدائق والرياض'),
  'Cocktail & dinner': ('Cocktail & dîner', 'استقبال وعشاء'),
  'Photo & 4K cinema': ('Photo & cinéma 4K', 'تصوير وفيديو 4K'),
  'Editorial portraits': ('Portraits éditoriaux', 'صور احترافية'),
  'Riad & sunset shoots': (
    'Séances riad & coucher du soleil',
    'جلسات رياض وغروب',
  ),
  'Photo & instant prints': (
    'Photo & tirages instantanés',
    'تصوير وطباعة فورية',
  ),
  'Bridal & stage florals': (
    'Bouquets & décor de scène',
    'باقات العروس وزينة المنصة',
  ),
  'Arch & aisle design': (
    'Arches & allée de cérémonie',
    'تصميم الأقواس والممرات',
  ),
  'Courtyard decor': ('Décoration de patio', 'تنسيق الأفنية والحدائق'),
  'Bouquets & table styling': (
    'Bouquets & art de la table',
    'باقات وتنسيق الطاولات',
  ),
  'Three-course Moroccan wedding feast with pastilla, mechoui, and mint tea service for 150+ guests.':
      (
        'Menu marocain en trois services avec pastilla, méchoui et thé à la menthe pour 150+ invités.',
        'وليمة زفاف مغربية من ثلاثة أطباق تشمل البسطيلة والمشوي وخدمة الشاي لأكثر من 150 ضيفاً.',
      ),
  'Full-service bridal reception catering with live pastry stations and uniformed table staff.':
      (
        'Service traiteur complet avec ateliers de pâtisserie et équipe de salle en uniforme.',
        'خدمة تموين متكاملة لحفلات الزفاف مع ركن حلويات مباشر وطاقم تقديم محترف.',
      ),
  'Seasonal Moroccan and Mediterranean plated menus tailored for garden and courtyard weddings.':
      (
        'Menus de saison marocains et méditerranéens pensés pour les mariages en jardin ou riad.',
        'قوائم موسمية مغربية ومتوسطية مصممة خصيصاً لحفلات الحدائق والرياض.',
      ),
  'Welcome tea reception, Moroccan sweets buffet, and late-night dinner service.':
      (
        'Accueil au thé, buffet de pâtisseries marocaines et service du dîner en soirée.',
        'استقبال بالشاي وبوفيه حلويات مغربية وخدمة عشاء مسائية متكاملة.',
      ),
  'Full-day wedding photography, aerial venue coverage, and a highlight film.': (
    'Reportage photo complet, vues aériennes du lieu et film récapitulatif.',
    'تغطية تصوير كاملة طوال اليوم مع تصوير جوي وفيلم ملخص للحفل.',
  ),
  'Two-photographer documentary coverage from bridal preparation through the evening celebration.':
      (
        'Deux photographes des préparatifs de la mariée jusqu’à la fin de la soirée.',
        'تغطية بمصورَين من تحضيرات العروس حتى نهاية السهرة.',
      ),
  'Natural-light couple portraits, family group sessions, and linen-bound printed albums.':
      (
        'Portraits en lumière naturelle, photos de famille et albums reliés en lin.',
        'صور للزوجين بإضاءة طبيعية وجلسات عائلية مع ألبومات مطبوعة فاخرة.',
      ),
  'Ceremony and reception coverage with a next-day preview gallery and guest photo prints.':
      (
        'Couverture de la cérémonie avec galerie dès le lendemain et tirages pour les invités.',
        'تغطية الحفل والاستقبال مع معرض صور في اليوم التالي وطباعة فورية للضيوف.',
      ),
  'Custom bridal bouquets, amariya floral styling, and candlelit table centerpieces.':
      (
        'Bouquets sur mesure, décoration florale de l’amariya et centres de table aux bougies.',
        'باقات عروس مخصصة وتزيين العمارية بالزهور وتنسيقات طاولات بالشموع.',
      ),
  'Seasonal rose and greenery ceremony arches, entrance installations, and table runners.':
      (
        'Arches de roses et feuillages de saison, décors d’entrée et chemins de table.',
        'أقواس ورود ونباتات موسمية وتنسيق المداخل ومفارش الطاولات.',
      ),
  'Fragrant citrus blossom and peony arrangements styled for open-air riad dinners.':
      (
        'Compositions parfumées de fleur d’oranger et pivoines pour dîners en plein air.',
        'تنسيقات عطرة من زهر البرتقال والفاوانيا المصممة لحفلات الرياض المفتوحة.',
      ),
  'Coordinated bridal party florals, sweetheart table arches, and brass candle styling.':
      (
        'Fleurs assorties pour le cortège, arche d’honneur et bougeoirs en laiton.',
        'تنسيقات متناسقة لباقات الحفل وقوس منصة العروسين مع شمعدانات نحاسية.',
      ),
  'Up to {0} guests': ('Jusqu’à {0} invités', 'حتى {0} ضيف'),
  'From {0}': ('À partir de {0}', 'ابتداء من {0}'),
  'Remove {0} from saved venues': (
    'Retirer {0} des favoris',
    'إزالة {0} من المفضلة',
  ),
  'Save {0}': ('Ajouter {0} aux favoris', 'حفظ {0}'),
  'Venue details': ('Détails du lieu', 'تفاصيل القاعة'),
  'Show venue photo {0}': ('Voir la photo {0}', 'عرض الصورة {0}'),
  'Available dates': ('Dates disponibles', 'المواعيد المتاحة'),
  'No dates published yet.': (
    'Aucune date publiée.',
    'لم يتم نشر أي مواعيد بعد.',
  ),
  'About the venue': ('À propos du lieu', 'عن القاعة'),
  'Request a quote': ('Demander un devis', 'طلب عرض سعر'),
  'Vendor offline. Drafts only.': (
    'Prestataire non connecté. Brouillons uniquement.',
    'القاعة غير مرتبطة بحساب. يمكنك حفظ مسودة فقط.',
  ),
  'Use any date': ('Toutes les dates', 'أي تاريخ'),
  'Choose date': ('Choisir une date', 'اختر تاريخاً'),
  'Minimum budget': ('Budget minimum', 'الحد الأدنى للميزانية'),
  'Maximum budget': ('Budget maximum', 'الحد الأقصى للميزانية'),
  'Amount in MAD': ('Montant en MAD', 'المبلغ بالدرهم'),
  'Enter at most {0}.': ('Maximum autorisé\xa0: {0}.', 'الحد الأقصى {0}.'),
  'Enter at least {0}.': ('Minimum requis\xa0: {0}.', 'الحد الأدنى {0}.'),
  'Enter a whole number from 0 to {0}.': (
    'Entrez un entier entre 0 et {0}.',
    'أدخل عدداً صحيحاً بين 0 و{0}.',
  ),
  'Narrow your search': ('Affiner la recherche', 'حدّد بحثك'),
  'Start with what you know. Leave the rest open.': (
    'Choisissez les critères qui vous intéressent.',
    'اختر ما يناسبك من المعايير.',
  ),
  'Location & date': ('Lieu et date', 'الموقع والتاريخ'),
  'CITY': ('VILLE', 'المدينة'),
  'WEDDING DATE': ('DATE DU MARIAGE', 'تاريخ الزفاف'),
  'Venue capacity': ('Capacité du lieu', 'سعة القاعة'),
  'Any': ('Tous', 'الكل'),
  'Up to 100': ('Jusqu’à 100', 'حتى 100'),
  'Venue budget': ('Budget du lieu', 'ميزانية القاعة'),
  'Starting price in MAD': ('Prix de départ en MAD', 'السعر الابتدائي بالدرهم'),
  'MINIMUM': ('MINIMUM', 'الحد الأدنى'),
  'MAXIMUM': ('MAXIMUM', 'الحد الأقصى'),
  'Any price': ('Tous les prix', 'أي سعر'),
  'Show 1 venue': ('Afficher 1 lieu', 'عرض قاعة واحدة'),
  'Show {0} venues': ('Afficher {0} lieux', 'عرض القاعات ({0})'),
  'Garden riad': ('Riad avec jardin', 'رياض بحديقة'),
  'Oceanfront terrace': ('Terrasse face à la mer', 'شرفة مطلة على البحر'),
  'A leafy courtyard with indoor dining and a late-night dance floor.': (
    'Un patio verdoyant, une salle de réception et une piste de danse.',
    'فناء أخضر وقاعة طعام داخلية وساحة رقص ليلية.',
  ),
  'An open-air terrace with Atlantic views and a covered dining pavilion.': (
    'Une terrasse sur l’Atlantique et un espace couvert pour le dîner.',
    'شرفة مفتوحة تطل على المحيط الأطلسي وجناح مغطى لتناول الطعام.',
  ),
  '{0} of {1} tasks complete': (
    '{0} tâches terminées sur {1}',
    'أنجزت {0} من أصل {1} مهام',
  ),
  'Track your plans and the venues you contact.': (
    'Suivez vos préparatifs et vos demandes.',
    'تابع خططك وطلباتك للقاعات.',
  ),
  'Wedding checklist progress': (
    'Avancement des préparatifs',
    'تقدم مهام الزفاف',
  ),
  'Planning tools': ('Outils de préparation', 'أدوات التخطيط'),
  'Checklist': ('Liste des tâches', 'قائمة المهام'),
  '{0} tasks left': ('{0} tâches restantes', 'المهام المتبقية {0}'),
  'Budget': ('Budget', 'الميزانية'),
  'Track estimated costs': (
    'Suivre les dépenses prévues',
    'تابع التكاليف المقدرة',
  ),
  'Guest list': ('Liste des invités', 'قائمة الضيوف'),
  '{0} guests planned': ('{0} invités prévus', 'عدد الضيوف المتوقع {0}'),
  'Venue requests': ('Demandes de devis', 'طلبات عروض الأسعار'),
  'Review your quote requests': ('Consulter vos demandes', 'راجع طلباتك'),
  'Keep track of estimates in MAD.': (
    'Suivez les estimations en MAD.',
    'تابع التقديرات بالدرهم.',
  ),
  'TOTAL ESTIMATE': ('TOTAL ESTIMÉ', 'المجموع التقديري'),
  'Across {0} categories': ('Sur {0} catégories', 'عدد الفئات {0}'),
  'Estimates by category': ('Estimations par catégorie', 'التقديرات حسب الفئة'),
  '{0} estimate': ('Estimation pour {0}', 'تقدير تكلفة {0}'),
  'Plan how many people to invite.': (
    'Estimez le nombre d’invités.',
    'حدّد عدد المدعوين.',
  ),
  'PLANNED GUESTS': ('INVITÉS PRÉVUS', 'الضيوف المتوقعون'),
  'Across {0} groups': ('Sur {0} groupes', 'عدد المجموعات {0}'),
  'Guest groups': ('Groupes d’invités', 'مجموعات الضيوف'),
  'Number of guests': ('Nombre d’invités', 'عدد الضيوف'),
  'Review your saved quote requests.': (
    'Consultez vos demandes de devis.',
    'راجع طلبات عروض الأسعار المحفوظة.',
  ),
  'No requests yet': ('Aucune demande', 'لا توجد طلبات بعد'),
  'Choose a venue to prepare a quote request.': (
    'Choisissez un lieu pour demander un devis.',
    'اختر قاعة لطلب عرض سعر.',
  ),
  'Venue': ('Lieu', 'القاعة'),
  'Family': ('Famille', 'العائلة'),
  'Friends': ('Amis', 'الأصدقاء'),
  'Other guests': ('Autres invités', 'ضيوف آخرون'),
  'Set the wedding date': ('Fixer la date du mariage', 'تحديد تاريخ الزفاف'),
  'Choose a venue': ('Choisir un lieu', 'اختيار القاعة'),
  'Compare your saved venues': ('Comparer les favoris', 'قارن قاعاتك المفضلة'),
  'Confirm the guest list': ('Confirmer les invités', 'تأكيد قائمة الضيوف'),
  'Review your guest count': (
    'Vérifier le nombre d’invités',
    'راجع عدد الضيوف',
  ),
  'Book a photographer': ('Réserver un photographe', 'حجز مصور'),
  'Browse wedding vendors': ('Voir les prestataires', 'تصفح مقدمي الخدمات'),
  'Quote request': ('Demande de devis', 'طلب عرض سعر'),
  'Choose a published date to send a request to the vendor inbox.': (
    'Choisissez une date publiée pour contacter le prestataire.',
    'اختر موعداً منشوراً لإرسال طلب إلى صاحب القاعة.',
  ),
  'Prepare a quote request. Drafts stay on this device.': (
    'Préparez un devis. Les brouillons restent sur cet appareil.',
    'حضّر طلباً. تبقى المسودات على هذا الجهاز.',
  ),
  'Wedding date': ('Date du mariage', 'تاريخ الزفاف'),
  'Choose a date today or later.': (
    'Choisissez aujourd’hui ou une date ultérieure.',
    'اختر اليوم أو تاريخاً لاحقاً.',
  ),
  'Choose an available date.': (
    'Choisissez une date disponible.',
    'اختر موعداً متاحاً.',
  ),
  'Estimated guests': ('Invités prévus', 'عدد الضيوف المتوقع'),
  'Enter 1 to {0} guests.': (
    'Entrez entre 1 et {0} invités.',
    'أدخل عدداً بين 1 و{0}.',
  ),
  'Your email': ('Votre e-mail', 'بريدك الإلكتروني'),
  'Enter a valid email address.': (
    'Entrez une adresse e-mail valide.',
    'أدخل بريداً إلكترونياً صالحاً.',
  ),
  'Message to the venue · optional': (
    'Message au prestataire · facultatif',
    'رسالة إلى القاعة · اختيارية',
  ),
  'Tell us what you have in mind': (
    'Décrivez votre projet',
    'أخبرنا بما ترغب فيه',
  ),
  'Use at most 2,000 characters.': (
    'Limite de 2 000 caractères.',
    'الحد الأقصى 2000 حرف.',
  ),
  'Saving…': ('Enregistrement…', 'جارٍ الحفظ…'),
  'Send quote request': ('Envoyer la demande', 'إرسال الطلب'),
  'Save quote request': ('Enregistrer la demande', 'حفظ الطلب'),
  'A quote does not reserve a date.': (
    'Un devis ne réserve pas la date.',
    'طلب عرض السعر لا يحجز الموعد.',
  ),
  'Sign in from Profile to send requests.': (
    'Connectez-vous dans Profil pour envoyer une demande.',
    'سجّل الدخول من حسابي لإرسال الطلب.',
  ),
  'Request saved': ('Demande enregistrée', 'تم حفظ الطلب'),
  'Your request reached the inbox of {0}.': (
    'Votre demande a été transmise à {0}.',
    'وصل طلبك إلى صندوق وارد {0}.',
  ),
  'Waiting for confirmation. We will retry automatically.': (
    'En attente de confirmation. Nouvel essai automatique.',
    'بانتظار التأكيد. سنعيد المحاولة تلقائياً.',
  ),
  'Request rejected. Check the date and details.': (
    'Demande refusée. Vérifiez la date et les détails.',
    'رُفض الطلب. تحقق من التاريخ والتفاصيل.',
  ),
  'Could not save the request on this device. Try again.': (
    'Échec de l’enregistrement local. Réessayez.',
    'تعذر حفظ الطلب على الجهاز. أعد المحاولة.',
  ),
  'Draft saved on this device. No message was sent.': (
    'Brouillon enregistré sur cet appareil. Aucun message envoyé.',
    'حُفظت المسودة على الجهاز ولم يتم إرسال أي رسالة.',
  ),
  'WHAT HAPPENS NEXT': ('PROCHAINE ÉTAPE', 'الخطوة التالية'),
  'You can review the request and its details in My wedding.': (
    'Consultez les détails dans Mon mariage.',
    'راجع تفاصيل الطلب في قسم زفافي.',
  ),
  'Back to Explore': ('Retour à Explorer', 'العودة إلى اكتشف'),
  'Go to My wedding': ('Voir Mon mariage', 'الانتقال إلى زفافي'),
  'Delivered to vendor': ('Transmis au prestataire', 'وصل إلى مقدم الخدمة'),
  'Pending delivery': ('En attente d’envoi', 'بانتظار الإرسال'),
  'Request rejected': ('Demande refusée', 'رُفض الطلب'),
  'Local draft': ('Brouillon local', 'مسودة محلية'),
  'Session expired. Sign in again.': (
    'Session expirée. Reconnectez-vous.',
    'انتهت الجلسة. سجّل الدخول مجدداً.',
  ),
  'Planner changed on another device': (
    'Plan modifié sur un autre appareil',
    'تم تعديل الخطة على جهاز آخر',
  ),
  'Local save failed': (
    'Échec de l’enregistrement local',
    'تعذر الحفظ على الجهاز',
  ),
  'Check your wedding date and values': (
    'Vérifiez la date et les montants',
    'تحقق من تاريخ الزفاف والقيم',
  ),
  'Waiting to sync': ('Synchronisation en attente', 'بانتظار المزامنة'),
  'Changes synced': ('Modifications synchronisées', 'تمت المزامنة'),
  'Stored on this device': (
    'Enregistré sur cet appareil',
    'محفوظ على هذا الجهاز',
  ),
  'Language': ('Langue', 'اللغة'),
  'Offline. Session closed on this device only.': (
    'Hors ligne. Déconnexion locale uniquement.',
    'أنت غير متصل. أُغلقت الجلسة على هذا الجهاز فقط.',
  ),
  'Reload planner?': ('Recharger les préparatifs ?', 'إعادة تحميل الخطة؟'),
  'Replace unsynced planning changes with the server copy?': (
    'Remplacer les modifications locales par la version du serveur ?',
    'هل تريد استبدال التغييرات المحلية بنسخة الخادم؟',
  ),
  'Reload': ('Recharger', 'إعادة التحميل'),
  'Sync': ('Synchroniser', 'مزامنة'),
  'Could not connect. Try again.': (
    'Connexion impossible. Réessayez.',
    'تعذر الاتصال. أعد المحاولة.',
  ),
  'Guest': ('Invité', 'زائر'),
  'Sign in for cloud sync and vendor delivery.': (
    'Connectez-vous pour synchroniser et envoyer vos demandes.',
    'سجّل الدخول للمزامنة وإرسال الطلبات.',
  ),
  'ACCOUNT': ('COMPTE', 'الحساب'),
  'Save your wedding plan and send requests to venues.': (
    'Enregistrez vos préparatifs et contactez les lieux.',
    'احفظ خطة زفافك وأرسل طلباتك إلى القاعات.',
  ),
  'Sign in to sync your plan and messages.': (
    'Connectez-vous pour synchroniser votre plan et vos messages.',
    'سجّل الدخول لمزامنة خطتك ورسائلك.',
  ),
  'Show password': ('Afficher le mot de passe', 'إظهار كلمة المرور'),
  'Hide password': ('Masquer le mot de passe', 'إخفاء كلمة المرور'),
  'Create your wedding': ('Créez votre mariage', 'أنشئ حفل زفافك'),
  'Search venues and services to build your day.': (
    'Recherchez des lieux et services pour organiser votre journée.',
    'ابحث عن القاعات والخدمات لتنظيم يوم زفافك.',
  ),
  'Save a quote draft in your wedding plan.': (
    'Enregistrez un brouillon de devis dans votre plan de mariage.',
    'احفظ مسودة طلب السعر في خطة زفافك.',
  ),
  'Vendor & admin portal': (
    'Espace prestataires & admin',
    'بوابة مقدمي الخدمات والإدارة',
  ),
  'Vendor portal': ('Espace prestataire', 'بوابة مقدم الخدمة'),
  'VENDOR PORTAL': ('ESPACE PRESTATAIRE', 'بوابة مقدم الخدمة'),
  'Vendor sign in': ('Connexion prestataire', 'دخول مقدم الخدمة'),
  'Apply as a vendor': ('Devenir prestataire', 'التسجيل كمقدم خدمة'),
  'Separate workspace for venue partners and administrators.': (
    'Espace dédié aux propriétaires de lieux et aux administrateurs.',
    'مساحة منفصلة لأصحاب القاعات والمسؤولين.',
  ),
  'Apply to manage your venue calendar and quote inbox.': (
    'Demandez l’accès pour gérer votre calendrier et vos demandes.',
    'تقدّم بطلب لإدارة مواعيد قاعتك وطلبات العروض.',
  ),
  'Sign in to manage your venue dates and requests.': (
    'Connectez-vous pour gérer les disponibilités et les demandes.',
    'سجّل الدخول لإدارة مواعيد القاعة والطلبات.',
  ),
  'You are currently signed in with a wedding planning account. Sign out to use a vendor or admin account.':
      (
        'Vous êtes connecté avec un compte mariage. Déconnectez-vous pour accéder à un compte prestataire ou admin.',
        'أنت مسجّل الدخول بحساب تخطيط الزفاف. سجّل الخروج لاستخدام حساب مقدم خدمة أو مسؤول.',
      ),
  'Sign in': ('Se connecter', 'تسجيل الدخول'),
  'Create account': ('Créer un compte', 'إنشاء حساب'),
  'Guest plans and account plans are separate.': (
    'Les préparatifs du mode invité restent séparés du compte.',
    'خطة الزائر منفصلة عن خطة الحساب.',
  ),
  'Edit name': ('Modifier le nom', 'تعديل الاسم'),
  'Name': ('Nom', 'الاسم'),
  'Enter a name of 1 to 80 characters.': (
    'Entrez un nom de 1 à 80 caractères.',
    'أدخل اسماً من حرف إلى 80 حرفاً.',
  ),
  'Vendor inbox': ('Espace prestataire', 'صندوق وارد مقدم الخدمة'),
  'Manage dates and requests': (
    'Gérer les dates et les demandes',
    'إدارة المواعيد والطلبات',
  ),
  'Preferences': ('Préférences', 'التفضيلات'),
  'Location': ('Ville', 'الموقع'),
  'Help': ('Aide', 'المساعدة'),
  'Frequently asked questions': ('Questions fréquentes', 'الأسئلة الشائعة'),
  'Choose a city and date to find available venues. Sign in to send requests. A quote does not reserve a date.':
      (
        'Choisissez une ville et une date. Connectez-vous pour envoyer une demande. Un devis ne réserve pas la date.',
        'اختر مدينة وتاريخاً للبحث عن القاعات. سجّل الدخول لإرسال طلب. عرض السعر لا يحجز الموعد.',
      ),
  'Sign out': ('Se déconnecter', 'تسجيل الخروج'),
  'Email already registered.': (
    'Cette adresse est déjà inscrite.',
    'البريد الإلكتروني مسجل بالفعل.',
  ),
  'Incorrect email or password.': (
    'Adresse ou mot de passe incorrect.',
    'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  ),
  'Please wait and try again.': (
    'Patientez avant de réessayer.',
    'انتظر ثم أعد المحاولة.',
  ),
  'Check your details.': ('Vérifiez vos informations.', 'تحقق من بياناتك.'),
  'Password': ('Mot de passe', 'كلمة المرور'),
  'Use 10 to 128 characters.': (
    'Utilisez de 10 à 128 caractères.',
    'استخدم من 10 إلى 128 حرفاً.',
  ),
  'Please wait…': ('Veuillez patienter…', 'يرجى الانتظار…'),
  'Could not update availability.': (
    'Mise à jour impossible.',
    'تعذر تحديث المواعيد.',
  ),
  'Refresh': ('Actualiser', 'تحديث'),
  'No assigned venues': ('Aucun lieu associé', 'لا توجد قاعات مرتبطة'),
  'Share this account ID with the directory administrator to link your venue.': (
    'Pour associer votre lieu, communiquez cet identifiant à l’administrateur.',
    'شارك معرّف الحساب هذا مع المسؤول لربط قاعتك.',
  ),
  'Publish available dates. Remove a date when it is booked.': (
    'Publiez les dates libres. Retirez les dates réservées.',
    'انشر المواعيد المتاحة واحذف أي موعد تم حجزه.',
  ),
  'Publish date': ('Publier une date', 'نشر موعد'),
  'Morocco': ('Maroc', 'المغرب'),
  'Ain Diab': ('Aïn Diab', 'عين الذئاب'),
  'Test mode · No real payments': (
    'Mode test · Aucun paiement réel',
    'وضع التجربة · لا توجد مدفوعات حقيقية',
  ),
  'Register as a vendor': (
    'S’inscrire comme prestataire',
    'التسجيل كمقدم خدمة',
  ),
  'An admin must verify your business first.': (
    'Un administrateur doit d’abord vérifier votre entreprise.',
    'يجب أن يتحقق المسؤول من نشاطك أولاً.',
  ),
  'Business name': ('Nom de l’entreprise', 'اسم النشاط التجاري'),
  'Business phone': ('Téléphone professionnel', 'هاتف العمل'),
  'Super admin': ('Administrateur principal', 'المسؤول الرئيسي'),
  'Verified vendor': ('Prestataire vérifié', 'مقدم خدمة معتمد'),
  'Pending verification': ('En attente de vérification', 'بانتظار التحقق'),
  'Vendor access denied': (
    'Accès prestataire refusé',
    'تم رفض صلاحيات مقدم الخدمة',
  ),
  'Customer': ('Client', 'عميل'),
  'Your application is awaiting admin verification.': (
    'Votre demande est en cours de vérification.',
    'طلبك بانتظار مراجعة المسؤول.',
  ),
  'Vendor access was declined or revoked.': (
    'L’accès prestataire a été refusé ou retiré.',
    'تم رفض أو سحب صلاحيات مقدم الخدمة.',
  ),
  'Vendor verification': (
    'Vérification des prestataires',
    'التحقق من مقدمي الخدمات',
  ),
  'SUPER ADMIN': ('SUPER ADMIN', 'المشرف العام'),
  'Dashboard': ('Tableau de bord', 'لوحة التحكم'),
  'Requests': ('Demandes', 'الطلبات'),
  'Users': ('Utilisateurs', 'المستخدمون'),
  'Manage': ('Gérer', 'الإدارة'),
  'Admin dashboard': ('Tableau de bord admin', 'لوحة تحكم المشرف'),
  'Platform analytics, vendor requests, users, and catalog.': (
    'Statistiques, demandes prestataires, utilisateurs et catalogue.',
    'إحصائيات المنصة وطلبات مقدمي الخدمات والمستخدمين والكتالوج.',
  ),
  'USERS': ('UTILISATEURS', 'المستخدمون'),
  'PENDING': ('EN ATTENTE', 'قيد الانتظار'),
  'LISTINGS': ('ANNONCES', 'العروض'),
  'QUOTES': ('DEVIS', 'طلبات الأسعار'),
  'Users by role': ('Utilisateurs par rôle', 'المستخدمون حسب الدور'),
  'Distribution of registered accounts': (
    'Répartition des comptes inscrits',
    'توزيع الحسابات المسجلة',
  ),
  'Catalog by category': ('Catalogue par catégorie', 'العروض حسب الفئة'),
  'Active venues and vendor services': (
    'Lieux et services prestataires actifs',
    'القاعات والخدمات النشطة',
  ),
  'Listings by city': ('Annonces par ville', 'العروض حسب المدينة'),
  'Pending': ('En attente', 'قيد الانتظار'),
  'Rejected': ('Refusé', 'مرفوض'),
  'Vendor requests': ('Demandes prestataires', 'طلبات مقدمي الخدمات'),
  'Accept vendor account requests or revoke access.': (
    'Approuvez les comptes prestataires ou retirez l’accès.',
    'اقبل طلبات حسابات مقدمي الخدمات أو اسحب الصلاحيات.',
  ),
  'Approve vendor account': (
    'Approuver le compte prestataire',
    'الموافقة على حساب مقدم الخدمة',
  ),
  'Vendor can add their own venues and services.': (
    'Le prestataire pourra publier ses lieux et services.',
    'سيتمكن مقدم الخدمة من إضافة قاعاته وخدماته.',
  ),
  'Manage users': ('Gérer les utilisateurs', 'إدارة المستخدمين'),
  'Manage user roles, vendor access, and accounts.': (
    'Gérez les rôles, accès prestataires et comptes.',
    'إدارة أدوار المستخدمين وصلاحياتهم وحساباتهم.',
  ),
  'Make vendor': ('Passer prestataire', 'ترقية كمقدم خدمة'),
  'Make customer': ('Passer client', 'تحويل إلى عميل'),
  'Suspend': ('Suspendre', 'إيقاف'),
  'Delete': ('Supprimer', 'حذف'),
  'Delete user': ('Supprimer l’utilisateur', 'حذف المستخدم'),
  'Remove {0} permanently?': (
    'Supprimer {0} définitivement ?',
    'هل تريد حذف {0} نهائياً؟',
  ),
  'Manage catalog': ('Gérer le catalogue', 'إدارة الكتالوج'),
  'Add, edit, or delete venues and services across categories.': (
    'Ajoutez, modifiez ou supprimez lieux et services par catégorie.',
    'أضف أو عدّل أو احذف القاعات والخدمات في جميع الفئات.',
  ),
  'Add listing': ('Ajouter une offre', 'إضافة عرض'),
  'Update listing': ('Modifier l’offre', 'تحديث العرض'),
  'NEW LISTING': ('NOUVELLE OFFRE', 'عرض جديد'),
  'EDIT LISTING': ('MODIFIER L’OFFRE', 'تعديل العرض'),
  'CATEGORY': ('CATÉGORIE', 'الفئة'),
  'PHOTO': ('PHOTO', 'الصورة'),
  'Maximum guests': ('Nombre maximal d’invités', 'الحد الأقصى للضيوف'),
  'Venue type': ('Type de lieu', 'نوع القاعة'),
  'Specialty': ('Spécialité', 'التخصص'),
  'Description': ('Description', 'الوصف'),
  'Edit': ('Modifier', 'تعديل'),
  'Delete listing': ('Supprimer l’offre', 'حذف العرض'),
  'Delete {0} from the catalog?': (
    'Supprimer {0} du catalogue ?',
    'هل تريد حذف {0} من الكتالوج؟',
  ),
  'Could not save listing.': ('Enregistrement impossible.', 'تعذر حفظ العرض.'),
  'My listings': ('Mes offres', 'عروضي'),
  'Add, edit or delete what you sell': (
    'Ajoutez, modifiez ou supprimez vos services',
    'أضف أو عدّل أو احذف ما تقدمه',
  ),
  'Dates & inbox': ('Dates & messages', 'المواعيد والطلبات'),
  'Vendor dashboard': ('Tableau de bord prestataire', 'لوحة تحكم مقدم الخدمة'),
  'Overview': ('Vue d’ensemble', 'نظرة عامة'),
  'Manage listings': ('Gérer les offres', 'إدارة العروض'),
  'Today · {0}': ('Aujourd’hui · {0}', 'اليوم · {0}'),
  'Offline catalog · Retry': (
    'Catalogue hors connexion · Réessayer',
    'دليل دون اتصال · أعد المحاولة',
  ),
  'Listing unavailable': ('Offre indisponible', 'العرض غير متاح'),
  'This listing is no longer in the directory.': (
    'Cette offre ne figure plus dans le catalogue.',
    'هذا العرض لم يعد موجوداً في الدليل.',
  ),
  '{0} venue requests': ('{0} demandes de devis', '{0} طلب عرض سعر'),
  'Choose a category and add, edit, or delete what you offer.': (
    'Choisissez une catégorie pour ajouter, modifier ou supprimer vos offres.',
    'اختر فئة لإضافة أو تعديل أو حذف خدماتك وقاعاتك.',
  ),
  'No listings yet. Tap Add listing to publish your venue or service.': (
    'Aucune offre. Touchez Ajouter une offre pour publier.',
    'لا توجد عروض بعد. اضغط إضافة عرض لنشر قاعتك أو خدمتك.',
  ),
  'Add a venue under My listings to publish dates and receive quote requests.':
      (
        'Ajoutez un lieu dans Mes offres pour publier des dates et recevoir des demandes.',
        'أضف قاعة من تبويب عروضي لنشر المواعيد واستقبال الطلبات.',
      ),
  'No users in this group.': (
    'Aucun utilisateur dans cette catégorie.',
    'لا يوجد مستخدمون في هذه المجموعة.',
  ),
  'No data yet.': ('Aucune donnée.', 'لا توجد بيانات بعد.'),
  'TAP TO FILTER': ('TOUCHER POUR FILTRER', 'اضغط للتصفية'),
  'LIVE OVERVIEW': ('APERÇU EN DIRECT', 'نظرة مباشرة'),
  '{0} vendor requests waiting': (
    '{0} demandes prestataires en attente',
    '{0} طلبات مقدمي خدمات بانتظار المراجعة',
  ),
  '{0} active listings': ('{0} offres actives', '{0} عرضاً نشطاً'),
  'Tap to review requests or manage catalog': (
    'Touchez pour examiner les demandes ou gérer le catalogue',
    'اضغط لمراجعة الطلبات أو إدارة الكتالوج',
  ),
  'Review': ('Examiner', 'مراجعة'),
  'Approved': ('Approuvé', 'تمت الموافقة'),
  'Updated': ('Mis à jour', 'تم التحديث'),
  'Search users': ('Rechercher un utilisateur', 'ابحث عن مستخدم'),
  'Search listings': ('Rechercher une offre', 'ابحث عن عرض'),
  'No matching listings': ('Aucune offre trouvée', 'لا توجد عروض مطابقة'),
  'MY LISTINGS': ('MES OFFRES', 'عروضي'),
  'VENUES': ('LIEUX', 'القاعات'),
  'REQUESTS': ('DEMANDES', 'الطلبات'),
  'Check status': ('Vérifier le statut', 'تحقق من الحالة'),
  'Copy': ('Copier', 'نسخ'),
  'Email copied.': ('E-mail copié.', 'تم نسخ البريد الإلكتروني.'),
  'Review applications and access': (
    'Examiner les demandes et les accès',
    'مراجعة الطلبات والصلاحيات',
  ),
  'Assign a venue': ('Associer un lieu', 'ربط قاعة'),
  'No unassigned venues': (
    'Tous les lieux sont déjà affectés',
    'جميع القاعات مرتبطة بحسابات',
  ),
  'Approve': ('Approuver', 'موافقة'),
  'Revoke access': ('Retirer l’accès', 'سحب الصلاحيات'),
  'Reject': ('Refuser', 'رفض'),
  'I verified {0} and authorize access to {1}.': (
    'J’ai vérifié {0} et j’autorise l’accès à {1}.',
    'تحققت من {0} وأوافق على منحه صلاحيات إدارة {1}.',
  ),
  'Deny {0} access to all vendor tools?': (
    'Retirer à {0} l’accès à tous les outils prestataire ?',
    'منع {0} من استخدام جميع أدوات مقدم الخدمة؟',
  ),
  'Could not update access. Refresh and try again.': (
    'Échec de la mise à jour. Actualisez et réessayez.',
    'تعذر تحديث الصلاحيات. حدّث الصفحة وأعد المحاولة.',
  ),
  'Contact each business and verify venue ownership before approval.': (
    'Contactez chaque prestataire et vérifiez ses droits sur le lieu avant de l’approuver.',
    'اتصل بكل مقدم خدمة وتحقق من ملكية القاعة قبل الموافقة.',
  ),
  'No vendor applications': (
    'Aucune demande de prestataire',
    'لا توجد طلبات من مقدمي الخدمات',
  ),
  'Buy in demo': ('Réserver en mode test', 'حجز تجريبي'),
  'Test orders': ('Commandes test', 'الطلبات التجريبية'),
  'Simulated payments only': (
    'Paiements simulés uniquement',
    'محاكاة الدفع فقط',
  ),
  'Test booking confirmed': (
    'Réservation test confirmée',
    'تم تأكيد الحجز التجريبي',
  ),
  'No money was charged.': ('Aucun montant débité.', 'لم يتم خصم أي مبلغ.'),
  'Date or price changed. Choose again.': (
    'Date ou tarif modifié. Choisissez à nouveau.',
    'تغير التاريخ أو السعر. اختر من جديد.',
  ),
  'Customer account required.': ('Compte client requis.', 'يلزم حساب عميل.'),
  'Simulated checkout': ('Simulation de paiement', 'محاكاة الدفع'),
  'Test only. No real charge or reservation.': (
    'Test uniquement. Aucun débit ni réservation réelle.',
    'للتجربة فقط. لن يتم الدفع أو الحجز الفعلي.',
  ),
  'Simulate payment': ('Simuler le paiement', 'محاكاة الدفع'),
  'No test orders yet': ('Aucune commande test', 'لا توجد طلبات تجريبية'),
  'Reception hall': ('Salle de réception', 'قاعة حفلات'),
  'Sample venue for testing. No real booking or payment.': (
    'Lieu de démonstration. Aucune réservation ni paiement réel.',
    'قاعة تجريبية. لا يوجد حجز أو دفع حقيقي.',
  ),
  'Demo menu for 100 guests': (
    'Menu test pour 100 invités',
    'قائمة تجريبية لمئة ضيف',
  ),
  'Demo wedding photography': (
    'Photographie de mariage de démonstration',
    'خدمة تصوير تجريبية',
  ),
  'Demo floral arrangements': (
    'Compositions florales de démonstration',
    'تنسيقات زهور تجريبية',
  ),
  'Distribution of active city listings': (
    'Répartition des annonces actives par ville',
    'توزيع العروض النشطة حسب المدينة',
  ),
  'Tap a segment to inspect': (
    'Touchez un segment pour inspecter',
    'اضغط على جزء للمعاينة',
  ),
  'Tap a bar to inspect': (
    'Touchez une barre pour inspecter',
    'اضغط على عمود للمعاينة',
  ),
  'Open filter': ('Ouvrir le filtre', 'فتح التصفية'),
  'Share': ('Part', 'الحصة'),
};

String _foldCity(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[âàäá]'), 'a')
    .replaceAll(RegExp('[èêéë]'), 'e')
    .replaceAll(RegExp('[îïí]'), 'i')
    .replaceAll(RegExp('[ôöó]'), 'o')
    .replaceAll(RegExp('[ùûüú]'), 'u')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll(RegExp(r"[-’'\s]"), '');
final _cityIndex = {
  for (final entry in cityNames.entries)
    entry.key: _foldCity(
      '${entry.key}|${entry.value.$1}|${entry.value.$2}|${_translations[entry.key]?.$1 ?? ""}',
    ),
};
List<String> cityMatches(List<String> names, String query) {
  final needle = _foldCity(query);
  if (needle.isEmpty) return names;
  return names
      .where((name) => (_cityIndex[name] ?? _foldCity(name)).contains(needle))
      .toList();
}
