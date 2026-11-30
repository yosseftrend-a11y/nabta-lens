import 'dart:ui' show Color, Offset;

/// بيانات تجريبية — هتتبدل بالداتا سيت اللي هيبعتها المعهد.

enum ArtType { leafy, needle, daisy, umbel, succulent, lobed, flower }

class PlantArt {
  const PlantArt(this.type, this.leaf,
      {this.flower, this.eye, this.size = 1, this.stems = 4, this.tall = false, this.short = false});
  final ArtType type;
  final Color leaf;
  final Color? flower;
  final Color? eye;
  final double size;
  final int stems;
  final bool tall;
  final bool short;
}

class Care {
  const Care({required this.water, required this.sun, required this.soil, required this.season});
  final String water, sun, soil, season;
}

class GeoPoint {
  const GeoPoint(this.lat, this.lng, [this.accuracy]);
  final double lat, lng;
  final double? accuracy;

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng, if (accuracy != null) 'acc': accuracy};
  static GeoPoint fromJson(Map<String, dynamic> j) =>
      GeoPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble(), (j['acc'] as num?)?.toDouble());
}

class Zone {
  const Zone(this.id, this.name, this.x, this.y, this.w, this.h, this.tint);
  final String id, name;
  final double x, y, w, h; // مكان الحوض على خريطة العرض التجريبي (متر)
  final Color tint;
}

class Plant {
  const Plant({
    required this.id,
    required this.zone,
    required this.demoPos,
    this.geo,
    required this.name,
    required this.latin,
    required this.family,
    required this.art,
    required this.about,
    required this.care,
    required this.uses,
    required this.fact,
  });

  final String id;
  final String zone;

  /// مكانها على خريطة العرض التجريبي بالمتر.
  final Offset demoPos;

  /// مكانها الحقيقي — بيتسجّل من "وضع الفريق" قبل المعرض.
  final GeoPoint? geo;

  final String name, latin, family, about, fact;
  final PlantArt art;
  final Care care;
  final List<String> uses;

  /// الاسم من غير اللي بين الأقواس، للمساحات الصغيرة.
  String get shortName => name.split(' (').first;
}

const zones = <Zone>[
  Zone('herbs', 'الأعشاب العطرية', 3, 3, 25, 15, Color(0xFFDCEBD9)),
  Zone('seeds', 'البذور والتوابل', 33, 3, 24, 15, Color(0xFFEFE8C8)),
  Zone('flowers', 'الأزهار الطبية', 3, 23, 27, 14, Color(0xFFF1DFE0)),
  Zone('succ', 'النباتات العصارية', 35, 23, 22, 14, Color(0xFFD9E6E3)),
];

String zoneName(String id) => zones.firstWhere((z) => z.id == id, orElse: () => zones.first).name;

const plants = <Plant>[
  Plant(
    id: 'mint', zone: 'herbs', demoPos: Offset(8, 11),
    name: 'النعناع البلدي', latin: 'Mentha spicata', family: 'الفصيلة الشفوية',
    art: PlantArt(ArtType.leafy, Color(0xFF3F9B4F), stems: 5),
    about: 'عشب معمّر عطري، أوراقه بيضاوية مسنّنة ورائحته منعشة. بيتكاثر بسرعة بالسيقان الجارية تحت التربة، علشان كده بيتزرع غالبًا في أحواض لوحده.',
    care: Care(water: 'ري منتظم والتربة تفضل رطبة', sun: 'شمس جزئية أو نص ضل', soil: 'تربة خصبة غنية بالمادة العضوية', season: 'طول السنة، وأحسن نمو في الربيع'),
    uses: [
      'بيدخل في المشروبات والأكل بشكل يومي',
      'بيُستخرج منه زيت عطري بيدخل في صناعة الحلويات ومعجون الأسنان',
      'بيُستخدم تقليديًا كمشروب بعد الأكل للمساعدة على الهضم',
    ],
    fact: 'لو اتزرع جنب نباتات تانية في نفس الحوض ممكن يغطي عليها خلال موسم واحد.',
  ),
  Plant(
    id: 'basil', zone: 'herbs', demoPos: Offset(16, 9.5),
    name: 'الريحان', latin: 'Ocimum basilicum', family: 'الفصيلة الشفوية',
    art: PlantArt(ArtType.leafy, Color(0xFF2F8A3E), size: 1.25, stems: 4, flower: Color(0xFFF4F0F7)),
    about: 'عشب حولي أوراقه عريضة لامعة ورائحته قوية. بيحب الدفا، وبيتزرع في مصر على نطاق واسع لإنتاج الزيت العطري والأوراق المجففة.',
    care: Care(water: 'ري معتدل من غير ما الأرض تغرق', sun: 'شمس كاملة', soil: 'تربة جيدة الصرف', season: 'الربيع والصيف'),
    uses: [
      'زيته العطري بيدخل في العطور ومستحضرات التجميل',
      'أوراقه بتُستخدم طازة ومجففة في الأكل',
      'بيتصدّر من مصر كأعشاب مجففة وزيوت',
    ],
    fact: 'قطف الزهور أول ما تظهر بيخلّي النبات يطلّع أوراق أكتر.',
  ),
  Plant(
    id: 'thyme', zone: 'herbs', demoPos: Offset(23, 13),
    name: 'الزعتر', latin: 'Thymus vulgaris', family: 'الفصيلة الشفوية',
    art: PlantArt(ArtType.needle, Color(0xFF6F8F5A), stems: 9, flower: Color(0xFFD9A7C7), short: true),
    about: 'شجيرة صغيرة معمّرة، أوراقها دقيقة ورمادية خضرا. بتتحمل الجفاف، ورائحتها جاية من مادة الثيمول.',
    care: Care(water: 'ري قليل، وسيب التربة تنشف بين كل ريّة والتانية', sun: 'شمس كاملة', soil: 'تربة خفيفة رملية جيدة الصرف', season: 'طول السنة'),
    uses: [
      'بيدخل في التوابل والمخبوزات',
      'الثيمول اللي فيه بيدخل في بعض المطهرات وغسول الفم',
      'زيته العطري ليه استخدامات في الصناعات الدوائية والتجميلية',
    ],
    fact: 'كتر الري أكتر حاجة بتضر الزعتر، مش قلّته.',
  ),
  Plant(
    id: 'rosemary', zone: 'herbs', demoPos: Offset(13, 15.5),
    name: 'حصالبان (إكليل الجبل)', latin: 'Salvia rosmarinus', family: 'الفصيلة الشفوية',
    art: PlantArt(ArtType.needle, Color(0xFF4D7A5C), stems: 6, flower: Color(0xFF8FA7E0)),
    about: 'شجيرة خشبية معمّرة دايمة الخضرة، أوراقها إبرية ورائحتها قوية. أصلها من حوض البحر المتوسط وبتستحمل الحرارة والجفاف.',
    care: Care(water: 'ري قليل بعد ما يثبت في الأرض', sun: 'شمس كاملة', soil: 'تربة جيدة الصرف، ويستحمل التربة الفقيرة', season: 'طول السنة'),
    uses: [
      'بيدخل في الطبخ كعشب عطري',
      'زيته بيُستخدم في منتجات العناية بالشعر والبشرة',
      'بيتزرع كسياج أخضر عطري في الحدائق',
    ],
    fact: 'اسمه العلمي القديم كان Rosmarinus officinalis، واتنقل لجنس السالفيا من سنين قليلة.',
  ),
  Plant(
    id: 'fennel', zone: 'seeds', demoPos: Offset(40, 11),
    name: 'الشمر', latin: 'Foeniculum vulgare', family: 'الفصيلة الخيمية',
    art: PlantArt(ArtType.umbel, Color(0xFF7FAE5A), stems: 4, flower: Color(0xFFF2C230), tall: true),
    about: 'نبات عطري طويل، أوراقه خيطية ريشية وزهوره صفرا في شكل مظلة. المحصول الأساسي منه هو البذور.',
    care: Care(water: 'ري معتدل ومنتظم', sun: 'شمس كاملة', soil: 'تربة طميية جيدة الصرف', season: 'يتزرع في الخريف ويتحصد في الربيع'),
    uses: [
      'بذوره بتُستخدم كمشروب ساخن وتوابل',
      'بيُستخدم تقليديًا لتخفيف الانتفاخ والمغص',
      'بيُستخرج من بذوره زيت عطري',
    ],
    fact: 'كل حاجة في الشمر بتتاكل: البذور والأوراق والجزء المنتفخ اللي تحت.',
  ),
  Plant(
    id: 'coriander', zone: 'seeds', demoPos: Offset(50, 13),
    name: 'الكسبرة', latin: 'Coriandrum sativum', family: 'الفصيلة الخيمية',
    art: PlantArt(ArtType.umbel, Color(0xFF58A14A), stems: 5, flower: Color(0xFFF7F3EE)),
    about: 'نبات حولي، أوراقه السفلية عريضة والعلوية مقسمة وزهوره بيضا صغيرة. بيتزرع علشان الأوراق الخضرا والبذور الجافة.',
    care: Care(water: 'ري معتدل', sun: 'شمس كاملة أو جزئية', soil: 'تربة خصبة جيدة الصرف', season: 'محصول شتوي'),
    uses: [
      'الأوراق الخضرا والبذور الجافة من أساسيات المطبخ',
      'بيُستخرج من البذور زيت عطري بيدخل في صناعة النكهات',
      'بيتصدّر من مصر كبذور',
    ],
    fact: 'طعم الورق الأخضر مختلف تمامًا عن طعم البذور الجافة.',
  ),
  Plant(
    id: 'chamomile', zone: 'flowers', demoPos: Offset(8, 31),
    name: 'البابونج (الكاموميل)', latin: 'Matricaria chamomilla', family: 'الفصيلة المركبة',
    art: PlantArt(ArtType.daisy, Color(0xFF8BBF62), stems: 9, flower: Color(0xFFFFFFFF), eye: Color(0xFFF2B705)),
    about: 'نبات حولي شتوي، زهوره صغيرة بتويجات بيضا ووسط أصفر. محافظات بني سويف والفيوم من أهم مناطق زراعته في مصر.',
    care: Care(water: 'ري معتدل', sun: 'شمس كاملة', soil: 'يستحمل أنواع تربة كتير', season: 'يتزرع في الخريف وزهوره تتجمع في الربيع'),
    uses: [
      'زهوره المجففة بتُستخدم كمشروب ساخن مهدئ',
      'بيدخل في مستحضرات العناية بالبشرة والشعر',
      'من أهم النباتات الطبية اللي بتصدرها مصر',
    ],
    fact: 'الزهور بتتجمع على كذا دفعة في نفس الموسم لأن النبات بيفضل يطلّع زهور جديدة.',
  ),
  Plant(
    id: 'hibiscus', zone: 'flowers', demoPos: Offset(17, 33),
    name: 'الكركديه', latin: 'Hibiscus sabdariffa', family: 'الفصيلة الخبازية',
    art: PlantArt(ArtType.flower, Color(0xFF4F8A3A), stems: 3, flower: Color(0xFFB3123A)),
    about: 'نبات حولي بيحب الحر. الجزء المستخدم منه هو الكأس الأحمر اللحمي اللي بيحيط بالثمرة، مش الزهرة نفسها.',
    care: Care(water: 'ري منتظم في فترة النمو', sun: 'شمس كاملة وحرارة عالية', soil: 'تربة جيدة الصرف', season: 'يتزرع في الربيع ويتحصد في الخريف'),
    uses: [
      'الكؤوس المجففة بتتعمل مشروب ساقع أو سخن',
      'بيُستخدم كلون طبيعي في الأكل والمشروبات',
      'زراعته منتشرة في صعيد مصر',
    ],
    fact: 'اللون الأحمر الغامق جاي من صبغات الأنثوسيانين.',
  ),
  Plant(
    id: 'geranium', zone: 'flowers', demoPos: Offset(25, 30),
    name: 'العتر (الجيرانيوم العطري)', latin: 'Pelargonium graveolens', family: 'الفصيلة الغرنوقية',
    art: PlantArt(ArtType.lobed, Color(0xFF5C9A4B), stems: 5, flower: Color(0xFFE58FB3)),
    about: 'شجيرة معمّرة أوراقها مفصصة ولما تلمسها بتطلّع ريحة قريبة من الورد. زيته من أشهر الزيوت العطرية المصرية.',
    care: Care(water: 'ري معتدل، ومن غير ما الأرض تغرق', sun: 'شمس كاملة', soil: 'تربة جيدة الصرف', season: 'معمّر، وبيتحش أكتر من مرة في السنة'),
    uses: [
      'زيته بيدخل في صناعة العطور ومستحضرات التجميل',
      'بيُستخدم في الصابون ومنتجات العناية الشخصية',
      'مصر من أكبر منتجي زيت العتر في العالم',
    ],
    fact: 'الزيت بيتقطّر من الأوراق والسيقان، مش من الزهور.',
  ),
  Plant(
    id: 'aloe', zone: 'succ', demoPos: Offset(46, 31),
    name: 'الصبار (الألوة)', latin: 'Aloe vera', family: 'الفصيلة الأسفوديلية',
    art: PlantArt(ArtType.succulent, Color(0xFF6FA38A), stems: 9),
    about: 'نبات عصاري معمّر، أوراقه سميكة ومليانة جل شفاف. بيخزن الماية في أوراقه، فبيستحمل الجفاف لفترات طويلة.',
    care: Care(water: 'ري قليل جدًا، كل ما التربة تنشف تمامًا', sun: 'شمس ساطعة', soil: 'تربة رملية سريعة الصرف', season: 'طول السنة'),
    uses: [
      'الجل بيدخل في مستحضرات ترطيب البشرة',
      'بيُستخدم في منتجات العناية بعد التعرض للشمس',
      'سهل يتزرع في البيوت والأماكن الجافة',
    ],
    fact: 'النبات الواحد بيطلّع نباتات صغيرة جنبه، وممكن تتشال وتتزرع لوحدها.',
  ),
];

final plantsById = {for (final p in plants) p.id: p};
