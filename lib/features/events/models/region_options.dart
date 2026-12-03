/// State and district dropdown options for Peace Channel event reporting.
abstract final class EventRegionOptions {
  static const String defaultState = 'Nagaland';

  static const Map<String, List<String>> districtsByState =
      <String, List<String>>{
    'Nagaland': <String>[
      'Chümoukedima',
      'Dimapur',
      'Kiphire',
      'Kohima',
      'Longleng',
      'Meluri',
      'Mokokchung',
      'Mon',
      'Niuland',
      'Noklak',
      'Peren',
      'Phek',
      'Shamator',
      'Tseminyü',
      'Tuensang',
      'Wokha',
      'Zünheboto',
    ],
    'Assam': <String>[
      'Dibrugarh',
      'Guwahati / Kamrup Metro',
      'Jorhat',
      'Karbi Anglong',
      'Nagaon',
      'Silchar / Cachar',
      'Sonitpur',
      'Tinsukia',
      'Other',
    ],
    'Manipur': <String>[
      'Bishnupur',
      'Chandel',
      'Churachandpur',
      'Imphal East',
      'Imphal West',
      'Senapati',
      'Tamenglong',
      'Thoubal',
      'Ukhrul',
      'Other',
    ],
    'Meghalaya': <String>[
      'East Garo Hills',
      'East Jaintia Hills',
      'East Khasi Hills',
      'Ri Bhoi',
      'West Garo Hills',
      'West Jaintia Hills',
      'West Khasi Hills',
      'Other',
    ],
    'Mizoram': <String>[
      'Aizawl',
      'Champhai',
      'Kolasib',
      'Lawngtlai',
      'Lunglei',
      'Mamit',
      'Saiha',
      'Serchhip',
      'Other',
    ],
    'Arunachal Pradesh': <String>[
      'Changlang',
      'Itanagar / Papum Pare',
      'Lohit',
      'Lower Subansiri',
      'Tawang',
      'Tirap',
      'West Siang',
      'Other',
    ],
    'Sikkim': <String>[
      'Gangtok',
      'Gyalshing',
      'Mangan',
      'Namchi',
      'Pakyong',
      'Soreng',
    ],
    'Tripura': <String>[
      'Dhalai',
      'Gomati',
      'North Tripura',
      'Sepahijala',
      'South Tripura',
      'West Tripura',
      'Other',
    ],
    'Other': <String>['Other'],
  };

  static List<String> get states => districtsByState.keys.toList(growable: false);

  static List<String> districtsFor(String state) =>
      districtsByState[state] ?? const <String>['Other'];
}
