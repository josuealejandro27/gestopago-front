/// Catálogo maestro de datos geográficos, domicilios y opciones desplegables de México.
///
/// Provee listas normalizadas para:
/// - 32 Estados de la República Mexicana
/// - Municipios y alcaldías por estado
/// - Colonias y Códigos Postales sugeridos
/// - Tipos de vialidad (Calle, Avenida, Calzada, etc.)
/// - Ocupaciones profesionales normalizadas compatibles con validación estricta de backend
/// - Códigos LADA por región
/// - Países
class MexicoGeographyData {
  MexicoGeographyData._();

  /// Los 32 Estados de México (cumplen con regex estricto: letras, tildes y espacios).
  static const List<String> estados = [
    'Aguascalientes',
    'Baja California',
    'Baja California Sur',
    'Campeche',
    'Chiapas',
    'Chihuahua',
    'Ciudad de México',
    'Coahuila',
    'Colima',
    'Durango',
    'Estado de México',
    'Guanajuato',
    'Guerrero',
    'Hidalgo',
    'Jalisco',
    'Michoacán',
    'Morelos',
    'Nayarit',
    'Nuevo León',
    'Oaxaca',
    'Puebla',
    'Querétaro',
    'Quintana Roo',
    'San Luis Potosí',
    'Sinaloa',
    'Sonora',
    'Tabasco',
    'Tamaulipas',
    'Tlaxcala',
    'Veracruz',
    'Yucatán',
    'Zacatecas',
  ];

  /// Municipios y alcaldías principales por estado.
  static const Map<String, List<String>> municipiosPorEstado = {
    'Ciudad de México': [
      'Álvaro Obregón',
      'Azcapotzalco',
      'Benito Juárez',
      'Coyoacán',
      'Cuajimalpa de Morelos',
      'Cuauhtémoc',
      'Gustavo A. Madero',
      'Iztacalco',
      'Iztapalapa',
      'La Magdalena Contreras',
      'Miguel Hidalgo',
      'Milpa Alta',
      'Tláhuac',
      'Tlalpan',
      'Venustiano Carranza',
      'Xochimilco',
    ],
    'Morelos': [
      'Cuernavaca',
      'Jiutepec',
      'Temixco',
      'Cuautla',
      'Emiliano Zapata',
      'Yautepec',
      'Xochitepec',
      'Jojutla',
      'Zacatepec',
      'Tepoztlán',
      'Yecapixtla',
      'Ayala',
      'Puente de Ixtla',
      'Tlaltizapán',
      'Tlayacapan',
      'Huitzilac',
    ],
    'Estado de México': [
      'Toluca',
      'Ecatepec de Morelos',
      'Naucalpan de Juárez',
      'Tlalnepantla de Baz',
      'Nezahualcóyotl',
      'Chimalhuacán',
      'Cuautitlán Izcalli',
      'Metepec',
      'Atizapán de Zaragoza',
      'Huixquilucan',
      'Texcoco',
      'Coacalco de Berriozábal',
      'Ixtapaluca',
      'Tecámac',
      'Nicolás Romero',
      'Chalco',
      'Valle de Chalco',
    ],
    'Jalisco': [
      'Guadalajara',
      'Zapopan',
      'San Pedro Tlaquepaque',
      'Tonalá',
      'Tlajomulco de Zúñiga',
      'Puerto Vallarta',
      'El Salto',
      'Lagos de Moreno',
      'Tepatitlán de Morelos',
      'Ciudad Guzmán',
      'Ocotlán',
      'Arandas',
    ],
    'Nuevo León': [
      'Monterrey',
      'San Pedro Garza García',
      'San Nicolás de los Garza',
      'Guadalupe',
      'Apodaca',
      'General Escobedo',
      'Santa Catarina',
      'Juárez',
      'García',
      'Santiago',
      'Cadereyta Jiménez',
      'Linares',
    ],
    'Puebla': [
      'Puebla',
      'San Andrés Cholula',
      'San Pedro Cholula',
      'Tehuacán',
      'Atlixco',
      'San Martín Texmelucan',
      'Cuautlancingo',
      'Amozoc',
      'Huauchinango',
      'Teziutlán',
      'Chignahuapan',
      'Zacatlán',
    ],
    'Querétaro': [
      'Querétaro',
      'San Juan del Río',
      'El Marqués',
      'Corregidora',
      'Tequisquiapan',
      'Pedro Escobedo',
      'Cadereyta de Montes',
      'Ezequiel Montes',
      'Colón',
      'Jalpan de Serra',
    ],
    'Guanajuato': [
      'León',
      'Irapuato',
      'Celaya',
      'Salamanca',
      'Guanajuato',
      'San Miguel de Allende',
      'Silao de la Victoria',
      'Dolores Hidalgo',
      'San Francisco del Rincón',
      'Valle de Santiago',
      'Cortazar',
    ],
    'Veracruz': [
      'Veracruz',
      'Xalapa',
      'Coatzacoalcos',
      'Poza Rica de Hidalgo',
      'Córdoba',
      'Boca del Río',
      'Minatitlán',
      'Orizaba',
      'Tuxpan',
      'Cosoleacaque',
      'Papantla',
      'San Andrés Tuxtla',
    ],
    'Yucatán': [
      'Mérida',
      'Kanasín',
      'Valladolid',
      'Tizimín',
      'Progreso',
      'Umán',
      'Tekax',
      'Motul',
      'Ticul',
      'Izamal',
    ],
    'Quintana Roo': [
      'Benito Juárez',
      'Solidaridad',
      'Othón P. Blanco',
      'Cozumel',
      'Tulum',
      'Isla Mujeres',
      'Puerto Morelos',
      'Bacalar',
      'Felipe Carrillo Puerto',
    ],
    'Aguascalientes': [
      'Aguascalientes',
      'Jesús María',
      'Calvillo',
      'Rincón de Romos',
      'Pabellón de Arteaga',
    ],
    'Baja California': [
      'Tijuana',
      'Mexicali',
      'Ensenada',
      'Playas de Rosarito',
      'Tecate',
      'San Quintín',
    ],
    'Baja California Sur': [
      'La Paz',
      'Los Cabos',
      'Comondú',
      'Loreto',
      'Mulegé',
    ],
    'Campeche': [
      'Campeche',
      'Carmen',
      'Champotón',
      'Escárcega',
      'Calkiní',
    ],
    'Chiapas': [
      'Tuxtla Gutiérrez',
      'Tapachula',
      'San Cristóbal de las Casas',
      'Comitán de Domínguez',
      'Palenque',
      'Chiapa de Corzo',
    ],
    'Chihuahua': [
      'Chihuahua',
      'Juárez',
      'Cuauhtémoc',
      'Delicias',
      'Hidalgo del Parral',
      'Nuevo Casas Grandes',
    ],
    'Coahuila': [
      'Saltillo',
      'Torreón',
      'Monclova',
      'Piedras Negras',
      'Acuña',
      'Matamoros',
      'Ramos Arizpe',
    ],
    'Colima': [
      'Colima',
      'Manzanillo',
      'Villa de Álvarez',
      'Tecomán',
      'Armería',
    ],
    'Durango': [
      'Durango',
      'Gómez Palacio',
      'Lerdo',
      'Santiago Papasquiaro',
      'Pueblo Nuevo',
    ],
    'Guerrero': [
      'Acapulco de Juárez',
      'Chilpancingo de los Bravo',
      'Iguala de la Independencia',
      'Zihuatanejo de Azueta',
      'Taxco de Alarcón',
    ],
    'Hidalgo': [
      'Pachuca de Soto',
      'Tulancingo de Bravo',
      'Tula de Allende',
      'Mineral de la Reforma',
      'Tepeji del Río de Ocampo',
      'Ixmiquilpan',
    ],
    'Michoacán': [
      'Morelia',
      'Uruapan',
      'Zamora',
      'Lázaro Cárdenas',
      'Zitácuaro',
      'Apatzingán',
      'Pátzcuaro',
    ],
    'Nayarit': [
      'Tepic',
      'Bahía de Banderas',
      'Compostela',
      'Santiago Ixcuintla',
      'Xalisco',
    ],
    'Oaxaca': [
      'Oaxaca de Juárez',
      'San Juan Bautista Tuxtepec',
      'Salina Cruz',
      'Juchitán de Zaragoza',
      'Santa Cruz Xoxocotlán',
      'Heroica Ciudad de Huajuapan de León',
    ],
    'San Luis Potosí': [
      'San Luis Potosí',
      'Soledad de Graciano Sánchez',
      'Ciudad Valles',
      'Matehuala',
      'Rioverde',
      'Tamazunchale',
    ],
    'Sinaloa': [
      'Culiacán',
      'Mazatlán',
      'Ahome',
      'Guasave',
      'Navolato',
      'Salvador Alvarado',
    ],
    'Sonora': [
      'Hermosillo',
      'Cajeme',
      'Nogales',
      'San Luis Río Colorado',
      'Navojoa',
      'Guaymas',
      'Puerto Peñasco',
    ],
    'Tabasco': [
      'Centro',
      'Cárdenas',
      'Comalcalco',
      'Huimanguillo',
      'Macuspana',
      'Paraíso',
    ],
    'Tamaulipas': [
      'Reynosa',
      'Matamoros',
      'Nuevo Laredo',
      'Ciudad Victoria',
      'Tampico',
      'Ciudad Madero',
      'Altamira',
    ],
    'Tlaxcala': [
      'Tlaxcala',
      'Apizaco',
      'Huamantla',
      'Chiautempan',
      'San Pablo del Monte',
    ],
    'Zacatecas': [
      'Zacatecas',
      'Guadalupe',
      'Fresnillo',
      'Jerez',
      'Rio Grande',
    ],
  };

  /// Sugerencias de colonias por municipio o alcaldía.
  static const Map<String, List<String>> coloniasPorMunicipio = {
    // Cuernavaca y Morelos
    'Cuernavaca': [
      'Centro',
      'Delicias',
      'Vista Hermosa',
      'Lomas de Cortés',
      'Acapantzingo',
      'Chapultepec',
      'Ocotepec',
      'Ahuatepec',
      'Palmira',
      'San Jerónimo',
      'Teopanzolco',
      'Cantarranas',
      'Rancho Cortés',
      'Tabachines',
      'Chamilpa',
    ],
    'Jiutepec': [
      'Centro',
      'Civac',
      'Progreso',
      'Tejalpa',
      'Campestre',
      'Jardines de la Hacienda',
      'Las Fuentes',
      'San Isidro',
      'Joyas del Agua',
    ],
    'Temixco': [
      'Centro',
      'Azteca',
      'Burgos',
      'Rubén Jaramillo',
      'Acatlipa',
      'Lomas del Carril',
      'Punta Verde',
      'Solidaridad',
    ],
    'Cuautla': [
      'Centro',
      'Cuautlixco',
      'Morelos',
      'Gabriel Tepepa',
      'Plan de Ayala',
      'Iztaccíhuatl',
      'Año de Juárez',
    ],
    // CDMX
    'Benito Juárez': [
      'Del Valle Centro',
      'Del Valle Norte',
      'Del Valle Sur',
      'Narvarte Poniente',
      'Narvarte Oriente',
      'Nápoles',
      'Portales Norte',
      'Portales Sur',
      'Mixcoac',
      'Insurgentes San Borja',
      'Álamos',
      'San Pedro de los Pinos',
      'Santa Cruz Atoyac',
      'Letrán Valle',
    ],
    'Cuauhtémoc': [
      'Centro',
      'Roma Norte',
      'Roma Sur',
      'Condesa',
      'Hipódromo Condesa',
      'Juárez',
      'Cuauhtémoc',
      'San Rafael',
      'Santa María la Ribera',
      'Doctores',
      'Obrera',
      'Peralvillo',
      'Tlatelolco',
    ],
    'Miguel Hidalgo': [
      'Polanco',
      'Lomas de Chapultepec',
      'Anzures',
      'San Miguel Chapultepec',
      'Escandón',
      'Tacubaya',
      'Ampliación Granada',
      'Periodista',
      'Popotla',
    ],
    'Coyoacán': [
      'Del Carmen',
      'Villa Coyoacán',
      'Campestre Coyoacán',
      'Copilco Universidad',
      'Paseos de Tasqueña',
      'Santa Catarina',
      'Culhuacán',
      'Parque San Andrés',
      'Prado Churubusco',
    ],
    'Álvaro Obregón': [
      'San Ángel',
      'Las Águilas',
      'Guadalupe Inn',
      'Florida',
      'Santa Fe',
      'Olivar de los Padres',
      'Progreso Tizapán',
    ],
    // Jalisco
    'Guadalajara': [
      'Centro',
      'Americana',
      'Ladrón de Guevara',
      'Providencia',
      'Chapalita',
      'Moderna',
      'Oblatos',
      'San Juan de Dios',
      'Colinas de San Javier',
      'Santa Tere',
    ],
    'Zapopan': [
      'Puerta de Hierro',
      'Ciudad Granja',
      'Paseos del Sol',
      'La Estancia',
      'Las Águilas',
      'Tabachines',
      'Valle Real',
      'Residencial Poniente',
      'Jardines del Sol',
    ],
    // Nuevo León
    'Monterrey': [
      'Centro',
      'Mitras Centro',
      'Mitras Norte',
      'Obispado',
      'Cumbres',
      'San Jerónimo',
      'Contry',
      'Vista Hermosa',
      'Anáhuac',
      'Tecnológico',
    ],
    'San Pedro Garza García': [
      'Del Valle',
      'Valle de San Ángel',
      'Fuentes del Valle',
      'San Pedro',
      'Tampiquito',
      'Carrizalejo',
    ],
    // Puebla
    'Puebla': [
      'Centro Histórico',
      'La Paz',
      'Angelópolis',
      'Huexotitla',
      'El Carmen',
      'Anzures',
      'San Manuel',
      'Amor',
      'Las Hadas',
      'Bella Vista',
    ],
    // Querétaro
    'Querétaro': [
      'Centro Histórico',
      'Juriquilla',
      'Carretas',
      'Álamos',
      'Calesa',
      'Jardines de la Hacienda',
      'Milenio III',
      'Jurica',
      'El Refugio',
      'El Campanario',
    ],
    // Estado de México
    'Toluca': [
      'Centro',
      'San Buenaventura',
      'San Sebastián',
      'La Magdalena',
      'Morelos',
      'Universidad',
    ],
    'Naucalpan de Juárez': [
      'Ciudad Satélite',
      'Lomas Verdes',
      'Echegaray',
      'La Florida',
      'San Mateo',
      'Boulevares',
    ],
    'Metepec': [
      'Centro',
      'La Providencia',
      'San Carlos',
      'Bellavista',
      'San Salvador Tizatlalli',
    ],
    // Guanajuato
    'Dolores Hidalgo': [
      'Centro',
      'Lindavista',
      'San Cristóbal',
      'Las Flores',
      'Vista Hermosa',
      'Mariano Balleza',
      'Guadalupe',
      'San Antonio',
    ],
    'León': [
      'Centro',
      'Andrade',
      'Jardines del Moral',
      'Valle del Campestre',
      'San Isidro',
      'Gran Jardín',
    ],
    'Irapuato': [
      'Centro',
      'Las Reynas',
      'Villas de Irapuato',
      'Moderna',
      'Los Cobos',
    ],
    'Celaya': [
      'Centro',
      'Las Fuentes',
      'Alameda',
      'Renacimiento',
      'Los Pinos',
    ],
    'Guanajuato': [
      'Centro',
      'Marfil',
      'Embajadoras',
      'San Javier',
      'Yerbabuena',
    ],
    'San Miguel de Allende': [
      'Centro',
      'San Antonio',
      'Guadalupe',
      'Independencia',
      'Los Frailes',
    ],
  };

  /// Colonias genéricas sugeridas para municipios no catalogados explícitamente.
  static const List<String> coloniasGenericas = [
    'Centro',
    'Residencial',
    'Jardines',
    'Las Flores',
    'San José',
    'San Antonio',
    'La Paz',
    'El Mirador',
    'Hidalgo',
    'Morelos',
    'Benito Juárez',
    'Valle Verde',
    'Bella Vista',
    'Progreso',
    'Santa María',
    'San Francisco',
  ];

  /// Códigos postales de referencia por municipio o alcaldía.
  static const Map<String, int> codigosPostalesReferencia = {
    'Cuernavaca': 62000,
    'Jiutepec': 62550,
    'Temixco': 62580,
    'Cuautla': 62740,
    'Emiliano Zapata': 62760,
    'Yautepec': 62730,
    'Xochitepec': 62790,
    'Benito Juárez': 3100,
    'Cuauhtémoc': 6000,
    'Miguel Hidalgo': 11560,
    'Coyoacán': 4000,
    'Álvaro Obregón': 1000,
    'Toluca': 50000,
    'Naucalpan de Juárez': 53100,
    'Metepec': 52140,
    'Ecatepec de Morelos': 55000,
    'Guadalajara': 44100,
    'Zapopan': 45100,
    'Monterrey': 64000,
    'San Pedro Garza García': 66220,
    'Puebla': 72000,
    'Querétaro': 76000,
    'Mérida': 97000,
    'Benito Juárez (Cancún)': 77500,
    'Solidaridad': 77710,
    'León': 37000,
    'Veracruz': 91700,
    'Xalapa': 91000,
    'Tijuana': 22000,
    'Mexicali': 21000,
    'Hermosillo': 83000,
    'Aguascalientes': 20000,
    'San Luis Potosí': 78000,
    'Pachuca de Soto': 42000,
    'Morelia': 58000,
    'Oaxaca de Juárez': 68000,
    'Dolores Hidalgo': 37800,
    'Guanajuato': 36000,
    'Irapuato': 36500,
    'Celaya': 38000,
    'Salamanca': 36700,
    'San Miguel de Allende': 37700,
    'Silao de la Victoria': 36100,
  };

  /// Tipos de vialidad para componer la dirección.
  static const List<String> tiposVialidad = [
    'Calle',
    'Avenida',
    'Calzada',
    'Boulevard',
    'Privada',
    'Circuito',
    'Andador',
    'Cerrada',
    'Paseo',
    'Carretera',
  ];

  /// Ocupaciones normalizadas (estrictamente solo letras y espacios, compatible con validación de backend).
  static const List<String> ocupaciones = [
    'Empleado del Sector Privado',
    'Servidor Publico',
    'Profesionista Independiente',
    'Comerciante o Empresario',
    'Ingeniero en Sistemas y TI',
    'Medico y Profesional de Salud',
    'Docente y Academico',
    'Contador y Finanzas',
    'Abogado y Servicios Juridicos',
    'Arquitecto y Constructor',
    'Tecnico Especializado',
    'Estudiante Universitario',
    'Jubilado o Pensionado',
    'Administrador de Empresas',
    'Consultor de Negocios',
    'Disenador y Comunicologo',
    'Otra profesion',
  ];

  /// LADAS telefónicas de México con nombre de ciudad.
  static const List<Map<String, dynamic>> ladas = [
    {'lada': 55, 'nombre': '55 - CDMX y Área Metropolitana'},
    {'lada': 33, 'nombre': '33 - Guadalajara, Jalisco'},
    {'lada': 81, 'nombre': '81 - Monterrey, Nuevo León'},
    {'lada': 777, 'nombre': '777 - Cuernavaca, Morelos'},
    {'lada': 222, 'nombre': '222 - Puebla, Puebla'},
    {'lada': 442, 'nombre': '442 - Querétaro, Querétaro'},
    {'lada': 998, 'nombre': '998 - Cancún, Quintana Roo'},
    {'lada': 999, 'nombre': '999 - Mérida, Yucatán'},
    {'lada': 664, 'nombre': '664 - Tijuana, Baja California'},
    {'lada': 477, 'nombre': '477 - León, Guanajuato'},
    {'lada': 614, 'nombre': '614 - Chihuahua, Chihuahua'},
    {'lada': 871, 'nombre': '871 - Torreón / La Laguna'},
    {'lada': 844, 'nombre': '844 - Saltillo, Coahuila'},
    {'lada': 444, 'nombre': '444 - San Luis Potosí, SLP'},
    {'lada': 229, 'nombre': '229 - Veracruz, Veracruz'},
    {'lada': 961, 'nombre': '961 - Tuxtla Gutiérrez, Chiapas'},
    {'lada': 449, 'nombre': '449 - Aguascalientes, Ags'},
    {'lada': 443, 'nombre': '443 - Morelia, Michoacán'},
    {'lada': 686, 'nombre': '686 - Mexicali, Baja California'},
    {'lada': 667, 'nombre': '667 - Culiacán, Sinaloa'},
    {'lada': 618, 'nombre': '618 - Durango, Durango'},
    {'lada': 311, 'nombre': '311 - Tepic, Nayarit'},
    {'lada': 312, 'nombre': '312 - Colima, Colima'},
    {'lada': 744, 'nombre': '744 - Acapulco, Guerrero'},
    {'lada': 771, 'nombre': '771 - Pachuca, Hidalgo'},
    {'lada': 951, 'nombre': '951 - Oaxaca, Oaxaca'},
    {'lada': 246, 'nombre': '246 - Tlaxcala, Tlaxcala'},
    {'lada': 981, 'nombre': '981 - Campeche, Campeche'},
    {'lada': 993, 'nombre': '993 - Villahermosa, Tabasco'},
    {'lada': 834, 'nombre': '834 - Ciudad Victoria, Tamaulipas'},
    {'lada': 612, 'nombre': '612 - La Paz, BCS'},
    {'lada': 492, 'nombre': '492 - Zacatecas, Zacatecas'},
    {'lada': 52, 'nombre': '52 - Clave Nacional México'},
  ];

  /// Países válidos (solo letras y espacios).
  static const List<String> paises = [
    'México',
    'Estados Unidos',
    'Canadá',
    'España',
    'Alemania',
    'Argentina',
    'Australia',
    'Austria',
    'Bélgica',
    'Bolivia',
    'Brasil',
    'Chile',
    'China',
    'Colombia',
    'Corea del Sur',
    'Costa Rica',
    'Cuba',
    'Dinamarca',
    'Ecuador',
    'El Salvador',
    'Finlandia',
    'Francia',
    'Grecia',
    'Guatemala',
    'Honduras',
    'Irlanda',
    'Italia',
    'Japón',
    'Nicaragua',
    'Noruega',
    'Países Bajos',
    'Panamá',
    'Paraguay',
    'Perú',
    'Polonia',
    'Portugal',
    'Reino Unido',
    'República Dominicana',
    'Rusia',
    'Suecia',
    'Suiza',
    'Uruguay',
    'Venezuela',
  ];

  /// Obtiene los municipios para un estado dado.
  static List<String> getMunicipios(String estado) {
    final list = municipiosPorEstado[estado];
    if (list != null && list.isNotEmpty) {
      return list;
    }
    return [
      'Centro',
      'Norte',
      'Sur',
      'Oriente',
      'Poniente',
      'Municipio Principal',
    ];
  }

  /// Obtiene las colonias para un municipio dado.
  static List<String> getColonias(String municipio) {
    final list = coloniasPorMunicipio[municipio];
    if (list != null && list.isNotEmpty) {
      return list;
    }
    return coloniasGenericas;
  }

  /// Sugiere un código postal aproximado para un municipio.
  static int getCodigoPostalSugerido(String municipio) {
    return codigosPostalesReferencia[municipio] ?? 62000;
  }

  /// Normaliza un nombre de estado (incluyendo variantes SEPOMEX/Zippopotam como "Distrito Federal")
  /// hacia uno de los 32 estados oficiales de [estados].
  static String? normalizeEstadoName(String raw) {
    final cleaned = _stripAccents(raw.trim().toLowerCase());
    if (cleaned.isEmpty) return null;

    const aliases = <String, String>{
      'distrito federal': 'Ciudad de México',
      'cdmx': 'Ciudad de México',
      'ciudad de mexico': 'Ciudad de México',
      'mexico': 'Estado de México',
      'estado de mexico': 'Estado de México',
      'edomex': 'Estado de México',
      'veracruz-llave': 'Veracruz',
      'veracruz de ignacio de la llave': 'Veracruz',
      'coahuila de zaragoza': 'Coahuila',
      'michoacan de ocampo': 'Michoacán',
      'queretaro de arteaga': 'Querétaro',
    };
    if (aliases.containsKey(cleaned)) {
      return aliases[cleaned];
    }

    for (final estado in estados) {
      if (_stripAccents(estado.toLowerCase()) == cleaned) {
        return estado;
      }
    }
    return null;
  }

  /// Quita acentos y diéresis para comparaciones tolerantes a tildes.
  static String stripAccents(String input) => _stripAccents(input);

  static String _stripAccents(String input) {
    const map = <String, String>{
      'á': 'a',
      'à': 'a',
      'ä': 'a',
      'â': 'a',
      'é': 'e',
      'è': 'e',
      'ë': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'ï': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ö': 'o',
      'ô': 'o',
      'ú': 'u',
      'ù': 'u',
      'ü': 'u',
      'û': 'u',
      'ñ': 'n',
      'Á': 'A',
      'À': 'A',
      'Ä': 'A',
      'Â': 'A',
      'É': 'E',
      'È': 'E',
      'Ë': 'E',
      'Ê': 'E',
      'Í': 'I',
      'Ì': 'I',
      'Ï': 'I',
      'Î': 'I',
      'Ó': 'O',
      'Ò': 'O',
      'Ö': 'O',
      'Ô': 'O',
      'Ú': 'U',
      'Ù': 'U',
      'Ü': 'U',
      'Û': 'U',
      'Ñ': 'N',
    };
    final sb = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  /// Resuelve instantáneamente Estado, Municipio/Alcaldía y Colonias sugeridas
  /// a partir de un Código Postal mexicano de 5 dígitos (catálogo offline SEPOMEX).
  static PostalCodeLookupResult? lookupPostalCodeOffline(String rawCp) {
    final trimmed = rawCp.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(trimmed)) return null;
    final cp = int.tryParse(trimmed);
    if (cp == null || cp < 1000 || cp > 99999) return null;

    for (final rule in _cpRangeRules) {
      if (cp >= rule.start && cp <= rule.end) {
        final estado = rule.estado;
        final validMunicipios = getMunicipios(estado);
        final municipio = validMunicipios.contains(rule.municipio)
            ? rule.municipio
            : validMunicipios.first;
        final exactColonias = _exactCpColonias[trimmed] ?? const <String>[];
        final merged = mergeColonias(exactColonias, getColonias(municipio));
        return PostalCodeLookupResult(
          estado: estado,
          municipio: municipio,
          colonias: merged,
          fromOnlineApi: false,
        );
      }
    }
    return null;
  }

  /// Une colonias exactas con el catálogo del municipio sin duplicados ni vacíos.
  static List<String> mergeColonias(
    List<String> primary,
    List<String> fallback,
  ) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in [...primary, ...fallback]) {
      final trimmed = item.trim();
      if (trimmed.isEmpty) continue;
      final key = _stripAccents(trimmed.toLowerCase());
      if (seen.add(key)) {
        result.add(trimmed);
      }
    }
    return result.isEmpty ? List<String>.from(coloniasGenericas) : result;
  }

  static const Map<String, List<String>> _exactCpColonias = {
    '03100': ['Del Valle Centro', 'Del Valle Norte', 'Del Valle Sur'],
    '06700': ['Roma Norte'],
    '11560': ['Polanco'],
    '37800': [
      'Centro',
      'Las Flores',
      'Vista Hermosa',
      'Lindavista',
      'San Cristóbal',
    ],
    '62000': ['Centro', 'Lomas de Cortés', 'Delicias'],
  };

  static const List<_CpRangeRule> _cpRangeRules = [
    // Ciudad de México (16 alcaldías por prefijo)
    _CpRangeRule(1000, 1999, 'Ciudad de México', 'Álvaro Obregón'),
    _CpRangeRule(2000, 2999, 'Ciudad de México', 'Azcapotzalco'),
    _CpRangeRule(3000, 3999, 'Ciudad de México', 'Benito Juárez'),
    _CpRangeRule(4000, 4999, 'Ciudad de México', 'Coyoacán'),
    _CpRangeRule(5000, 5999, 'Ciudad de México', 'Cuajimalpa de Morelos'),
    _CpRangeRule(6000, 6999, 'Ciudad de México', 'Cuauhtémoc'),
    _CpRangeRule(7000, 7999, 'Ciudad de México', 'Gustavo A. Madero'),
    _CpRangeRule(8000, 8999, 'Ciudad de México', 'Iztacalco'),
    _CpRangeRule(9000, 9999, 'Ciudad de México', 'Iztapalapa'),
    _CpRangeRule(10000, 10999, 'Ciudad de México', 'La Magdalena Contreras'),
    _CpRangeRule(11000, 11999, 'Ciudad de México', 'Miguel Hidalgo'),
    _CpRangeRule(12000, 12999, 'Ciudad de México', 'Milpa Alta'),
    _CpRangeRule(13000, 13999, 'Ciudad de México', 'Tláhuac'),
    _CpRangeRule(14000, 14999, 'Ciudad de México', 'Tlalpan'),
    _CpRangeRule(15000, 15999, 'Ciudad de México', 'Venustiano Carranza'),
    _CpRangeRule(16000, 16999, 'Ciudad de México', 'Xochimilco'),

    // Aguascalientes
    _CpRangeRule(20000, 20899, 'Aguascalientes', 'Aguascalientes'),
    _CpRangeRule(20900, 20999, 'Aguascalientes', 'Jesús María'),

    // Baja California
    _CpRangeRule(21000, 21999, 'Baja California', 'Mexicali'),
    _CpRangeRule(22000, 22699, 'Baja California', 'Tijuana'),
    _CpRangeRule(22700, 22749, 'Baja California', 'Playas de Rosarito'),
    _CpRangeRule(22750, 22999, 'Baja California', 'Ensenada'),

    // Baja California Sur
    _CpRangeRule(23000, 23399, 'Baja California Sur', 'La Paz'),
    _CpRangeRule(23400, 23599, 'Baja California Sur', 'Los Cabos'),
    _CpRangeRule(23600, 23999, 'Baja California Sur', 'Comondú'),

    // Campeche
    _CpRangeRule(24000, 24109, 'Campeche', 'Campeche'),
    _CpRangeRule(24110, 24399, 'Campeche', 'Carmen'),
    _CpRangeRule(24400, 24999, 'Campeche', 'Champotón'),

    // Coahuila
    _CpRangeRule(25000, 25899, 'Coahuila', 'Saltillo'),
    _CpRangeRule(25900, 25999, 'Coahuila', 'Ramos Arizpe'),
    _CpRangeRule(26000, 26199, 'Coahuila', 'Piedras Negras'),
    _CpRangeRule(26200, 26999, 'Coahuila', 'Acuña'),
    _CpRangeRule(27000, 27499, 'Coahuila', 'Torreón'),
    _CpRangeRule(27500, 27999, 'Coahuila', 'Matamoros'),

    // Colima
    _CpRangeRule(28000, 28199, 'Colima', 'Colima'),
    _CpRangeRule(28200, 28899, 'Colima', 'Manzanillo'),
    _CpRangeRule(28900, 28999, 'Colima', 'Villa de Álvarez'),

    // Chiapas
    _CpRangeRule(29000, 29299, 'Chiapas', 'Tuxtla Gutiérrez'),
    _CpRangeRule(29300, 29999, 'Chiapas', 'San Cristóbal de las Casas'),
    _CpRangeRule(30000, 30699, 'Chiapas', 'Comitán de Domínguez'),
    _CpRangeRule(30700, 30999, 'Chiapas', 'Tapachula'),

    // Chihuahua
    _CpRangeRule(31000, 31499, 'Chihuahua', 'Chihuahua'),
    _CpRangeRule(31500, 31999, 'Chihuahua', 'Cuauhtémoc'),
    _CpRangeRule(32000, 32999, 'Chihuahua', 'Juárez'),
    _CpRangeRule(33000, 33799, 'Chihuahua', 'Delicias'),
    _CpRangeRule(33800, 33999, 'Chihuahua', 'Hidalgo del Parral'),

    // Durango
    _CpRangeRule(34000, 34999, 'Durango', 'Durango'),
    _CpRangeRule(35000, 35149, 'Durango', 'Gómez Palacio'),
    _CpRangeRule(35150, 35999, 'Durango', 'Lerdo'),

    // Guanajuato
    _CpRangeRule(36000, 36099, 'Guanajuato', 'Guanajuato'),
    _CpRangeRule(36100, 36299, 'Guanajuato', 'Silao de la Victoria'),
    _CpRangeRule(36300, 36499, 'Guanajuato', 'San Francisco del Rincón'),
    _CpRangeRule(36500, 36699, 'Guanajuato', 'Irapuato'),
    _CpRangeRule(36700, 36999, 'Guanajuato', 'Salamanca'),
    _CpRangeRule(37000, 37699, 'Guanajuato', 'León'),
    _CpRangeRule(37700, 37799, 'Guanajuato', 'San Miguel de Allende'),
    _CpRangeRule(37800, 37899, 'Guanajuato', 'Dolores Hidalgo'),
    _CpRangeRule(38000, 38299, 'Guanajuato', 'Celaya'),
    _CpRangeRule(38300, 38399, 'Guanajuato', 'Cortazar'),
    _CpRangeRule(38400, 38999, 'Guanajuato', 'Valle de Santiago'),

    // Guerrero
    _CpRangeRule(39000, 39299, 'Guerrero', 'Chilpancingo de los Bravo'),
    _CpRangeRule(39300, 39999, 'Guerrero', 'Acapulco de Juárez'),
    _CpRangeRule(40000, 40799, 'Guerrero', 'Iguala de la Independencia'),
    _CpRangeRule(40800, 41999, 'Guerrero', 'Zihuatanejo de Azueta'),

    // Hidalgo
    _CpRangeRule(42000, 42179, 'Hidalgo', 'Pachuca de Soto'),
    _CpRangeRule(42180, 42299, 'Hidalgo', 'Mineral de la Reforma'),
    _CpRangeRule(42300, 42799, 'Hidalgo', 'Ixmiquilpan'),
    _CpRangeRule(42800, 43599, 'Hidalgo', 'Tula de Allende'),
    _CpRangeRule(43600, 43999, 'Hidalgo', 'Tulancingo de Bravo'),

    // Jalisco
    _CpRangeRule(44000, 44999, 'Jalisco', 'Guadalajara'),
    _CpRangeRule(45000, 45499, 'Jalisco', 'Zapopan'),
    _CpRangeRule(45500, 45599, 'Jalisco', 'San Pedro Tlaquepaque'),
    _CpRangeRule(45600, 45679, 'Jalisco', 'Tonalá'),
    _CpRangeRule(45680, 45899, 'Jalisco', 'El Salto'),
    _CpRangeRule(45900, 48299, 'Jalisco', 'Ocotlán'),
    _CpRangeRule(48300, 48999, 'Jalisco', 'Puerto Vallarta'),
    _CpRangeRule(49000, 49999, 'Jalisco', 'Ciudad Guzmán'),

    // Estado de México
    _CpRangeRule(50000, 52139, 'Estado de México', 'Toluca'),
    _CpRangeRule(52140, 52199, 'Estado de México', 'Metepec'),
    _CpRangeRule(52200, 52759, 'Estado de México', 'Toluca'),
    _CpRangeRule(52760, 52999, 'Estado de México', 'Huixquilucan'),
    _CpRangeRule(53000, 53999, 'Estado de México', 'Naucalpan de Juárez'),
    _CpRangeRule(54000, 54699, 'Estado de México', 'Tlalnepantla de Baz'),
    _CpRangeRule(54700, 54999, 'Estado de México', 'Cuautitlán Izcalli'),
    _CpRangeRule(55000, 55699, 'Estado de México', 'Ecatepec de Morelos'),
    _CpRangeRule(55700, 55739, 'Estado de México', 'Coacalco de Berriozábal'),
    _CpRangeRule(55740, 55999, 'Estado de México', 'Tecámac'),
    _CpRangeRule(56000, 56499, 'Estado de México', 'Texcoco'),
    _CpRangeRule(56500, 56699, 'Estado de México', 'Ixtapaluca'),
    _CpRangeRule(56700, 56999, 'Estado de México', 'Chalco'),
    _CpRangeRule(57000, 57999, 'Estado de México', 'Nezahualcóyotl'),

    // Michoacán
    _CpRangeRule(58000, 59599, 'Michoacán', 'Morelia'),
    _CpRangeRule(59600, 59999, 'Michoacán', 'Zamora'),
    _CpRangeRule(60000, 60899, 'Michoacán', 'Uruapan'),
    _CpRangeRule(60900, 61499, 'Michoacán', 'Lázaro Cárdenas'),
    _CpRangeRule(61500, 61999, 'Michoacán', 'Zitácuaro'),

    // Morelos
    _CpRangeRule(62000, 62499, 'Morelos', 'Cuernavaca'),
    _CpRangeRule(62500, 62549, 'Morelos', 'Tepoztlán'),
    _CpRangeRule(62550, 62579, 'Morelos', 'Jiutepec'),
    _CpRangeRule(62580, 62599, 'Morelos', 'Temixco'),
    _CpRangeRule(62600, 62729, 'Morelos', 'Cuernavaca'),
    _CpRangeRule(62730, 62739, 'Morelos', 'Yautepec'),
    _CpRangeRule(62740, 62759, 'Morelos', 'Cuautla'),
    _CpRangeRule(62760, 62779, 'Morelos', 'Emiliano Zapata'),
    _CpRangeRule(62780, 62789, 'Morelos', 'Zacatepec'),
    _CpRangeRule(62790, 62799, 'Morelos', 'Xochitepec'),
    _CpRangeRule(62800, 62999, 'Morelos', 'Jojutla'),

    // Nayarit
    _CpRangeRule(63000, 63699, 'Nayarit', 'Tepic'),
    _CpRangeRule(63700, 63999, 'Nayarit', 'Bahía de Banderas'),

    // Nuevo León
    _CpRangeRule(64000, 65999, 'Nuevo León', 'Monterrey'),
    _CpRangeRule(66000, 66199, 'Nuevo León', 'General Escobedo'),
    _CpRangeRule(66200, 66299, 'Nuevo León', 'San Pedro Garza García'),
    _CpRangeRule(66300, 66399, 'Nuevo León', 'Santa Catarina'),
    _CpRangeRule(66400, 66599, 'Nuevo León', 'San Nicolás de los Garza'),
    _CpRangeRule(66600, 66699, 'Nuevo León', 'Apodaca'),
    _CpRangeRule(66700, 67999, 'Nuevo León', 'Guadalupe'),

    // Oaxaca
    _CpRangeRule(68000, 68999, 'Oaxaca', 'Oaxaca de Juárez'),
    _CpRangeRule(69000, 69999, 'Oaxaca', 'Heroica Ciudad de Huajuapan de León'),
    _CpRangeRule(70000, 70599, 'Oaxaca', 'Juchitán de Zaragoza'),
    _CpRangeRule(70600, 70999, 'Oaxaca', 'Salina Cruz'),
    _CpRangeRule(71000, 71999, 'Oaxaca', 'Santa Cruz Xoxocotlán'),

    // Puebla
    _CpRangeRule(72000, 72799, 'Puebla', 'Puebla'),
    _CpRangeRule(72800, 72999, 'Puebla', 'San Andrés Cholula'),
    _CpRangeRule(73000, 74199, 'Puebla', 'San Martín Texmelucan'),
    _CpRangeRule(74200, 75699, 'Puebla', 'Atlixco'),
    _CpRangeRule(75700, 75999, 'Puebla', 'Tehuacán'),

    // Querétaro
    _CpRangeRule(76000, 76239, 'Querétaro', 'Querétaro'),
    _CpRangeRule(76240, 76899, 'Querétaro', 'El Marqués'),
    _CpRangeRule(76900, 76999, 'Querétaro', 'Corregidora'),

    // Quintana Roo
    _CpRangeRule(77000, 77499, 'Quintana Roo', 'Othón P. Blanco'),
    _CpRangeRule(77500, 77599, 'Quintana Roo', 'Benito Juárez'),
    _CpRangeRule(77600, 77699, 'Quintana Roo', 'Cozumel'),
    _CpRangeRule(77700, 77739, 'Quintana Roo', 'Solidaridad'),
    _CpRangeRule(77740, 77999, 'Quintana Roo', 'Tulum'),

    // San Luis Potosí
    _CpRangeRule(78000, 78429, 'San Luis Potosí', 'San Luis Potosí'),
    _CpRangeRule(78430, 78999, 'San Luis Potosí', 'Soledad de Graciano Sánchez'),
    _CpRangeRule(79000, 79999, 'San Luis Potosí', 'Ciudad Valles'),

    // Sinaloa
    _CpRangeRule(80000, 81199, 'Sinaloa', 'Culiacán'),
    _CpRangeRule(81200, 81999, 'Sinaloa', 'Ahome'),
    _CpRangeRule(82000, 82999, 'Sinaloa', 'Mazatlán'),

    // Sonora
    _CpRangeRule(83000, 83999, 'Sonora', 'Hermosillo'),
    _CpRangeRule(84000, 84999, 'Sonora', 'Nogales'),
    _CpRangeRule(85000, 85999, 'Sonora', 'Cajeme'),

    // Tabasco
    _CpRangeRule(86000, 86499, 'Tabasco', 'Centro'),
    _CpRangeRule(86500, 86999, 'Tabasco', 'Cárdenas'),

    // Tamaulipas
    _CpRangeRule(87000, 87999, 'Tamaulipas', 'Ciudad Victoria'),
    _CpRangeRule(88000, 88499, 'Tamaulipas', 'Nuevo Laredo'),
    _CpRangeRule(88500, 88799, 'Tamaulipas', 'Reynosa'),
    _CpRangeRule(88800, 88999, 'Tamaulipas', 'Matamoros'),
    _CpRangeRule(89000, 89999, 'Tamaulipas', 'Tampico'),

    // Tlaxcala
    _CpRangeRule(90000, 90299, 'Tlaxcala', 'Tlaxcala'),
    _CpRangeRule(90300, 90499, 'Tlaxcala', 'Apizaco'),
    _CpRangeRule(90500, 90999, 'Tlaxcala', 'Huamantla'),

    // Veracruz
    _CpRangeRule(91000, 91699, 'Veracruz', 'Xalapa'),
    _CpRangeRule(91700, 93999, 'Veracruz', 'Veracruz'),
    _CpRangeRule(94000, 94499, 'Veracruz', 'Orizaba'),
    _CpRangeRule(94500, 95999, 'Veracruz', 'Córdoba'),
    _CpRangeRule(96000, 96999, 'Veracruz', 'Coatzacoalcos'),

    // Yucatán
    _CpRangeRule(97000, 97369, 'Yucatán', 'Mérida'),
    _CpRangeRule(97370, 97699, 'Yucatán', 'Kanasín'),
    _CpRangeRule(97700, 97999, 'Yucatán', 'Valladolid'),

    // Zacatecas
    _CpRangeRule(98000, 98599, 'Zacatecas', 'Zacatecas'),
    _CpRangeRule(98600, 98999, 'Zacatecas', 'Guadalupe'),
    _CpRangeRule(99000, 99999, 'Zacatecas', 'Fresnillo'),
  ];

  /// Catálogo de rangos de ingreso mensual en incrementos de $5,000 MXN.
  static const List<IncomeRangeOption> rangosIngresoMensual = [
    IncomeRangeOption(label: 'Menor a \$5,000 MXN', amount: 4000.0),
    IncomeRangeOption(label: '\$5,000 a \$10,000 MXN', amount: 7500.0),
    IncomeRangeOption(label: '\$10,000 a \$15,000 MXN', amount: 12500.0),
    IncomeRangeOption(label: '\$15,000 a \$20,000 MXN', amount: 17500.0),
    IncomeRangeOption(label: '\$20,000 a \$25,000 MXN', amount: 22500.0),
    IncomeRangeOption(label: '\$25,000 a \$30,000 MXN', amount: 27500.0),
    IncomeRangeOption(label: 'Mayor a \$30,000 MXN', amount: 35000.0),
  ];

  static const Map<String, String> _mexicoLada3Digits = {
    '411': 'Cortazar, Gto.',
    '412': 'Comonfort, Gto.',
    '413': 'Apaseo, Gto.',
    '414': 'Tequisquiapan, Qro.',
    '415': 'San Miguel de Allende, Gto.',
    '417': 'Acámbaro, Gto.',
    '418': 'Dolores Hidalgo, Gto.',
    '419': 'San José Iturbide, Gto.',
    '427': 'San Juan del Río, Qro.',
    '428': 'San Felipe, Gto.',
    '429': 'Pénjamo, Gto.',
    '432': 'Romita, Gto.',
    '442': 'Querétaro, Qro.',
    '443': 'Morelia, Mich.',
    '444': 'San Luis Potosí, SLP',
    '449': 'Aguascalientes, Ags.',
    '452': 'Uruapan, Mich.',
    '456': 'Valle de Santiago, Gto.',
    '461': 'Celaya, Gto.',
    '462': 'Irapuato, Gto.',
    '464': 'Salamanca, Gto.',
    '466': 'Salvatierra, Gto.',
    '472': 'Silao, Gto.',
    '473': 'Guanajuato, Gto.',
    '476': 'San Francisco del Rincón, Gto.',
    '477': 'León, Gto.',
    '492': 'Zacatecas, Zac.',
    '222': 'Puebla, Pue.',
    '228': 'Xalapa, Ver.',
    '229': 'Veracruz, Ver.',
    '246': 'Tlaxcala, Tlax.',
    '271': 'Córdoba, Ver.',
    '272': 'Orizaba, Ver.',
    '311': 'Tepic, Nay.',
    '312': 'Colima, Col.',
    '322': 'Puerto Vallarta, Jal.',
    '612': 'La Paz, BCS',
    '614': 'Chihuahua, Chih.',
    '618': 'Durango, Dgo.',
    '624': 'Los Cabos, BCS',
    '644': 'Ciudad Obregón, Son.',
    '646': 'Ensenada, BC',
    '656': 'Ciudad Juárez, Chih.',
    '662': 'Hermosillo, Son.',
    '664': 'Tijuana, BC',
    '667': 'Culiacán, Sin.',
    '669': 'Mazatlán, Sin.',
    '686': 'Mexicali, BC',
    '722': 'Toluca, EdoMex',
    '735': 'Cuautla, Mor.',
    '744': 'Acapulco, Gro.',
    '747': 'Chilpancingo, Gro.',
    '771': 'Pachuca, Hgo.',
    '775': 'Tulancingo, Hgo.',
    '777': 'Cuernavaca, Mor.',
    '833': 'Tampico, Tamps.',
    '834': 'Ciudad Victoria, Tamps.',
    '844': 'Saltillo, Coah.',
    '867': 'Nuevo Laredo, Tamps.',
    '868': 'Matamoros, Tamps.',
    '871': 'Torreón, Coah.',
    '899': 'Reynosa, Tamps.',
    '921': 'Coatzacoalcos, Ver.',
    '951': 'Oaxaca, Oax.',
    '961': 'Tuxtla Gutiérrez, Chis.',
    '962': 'Tapachula, Chis.',
    '981': 'Campeche, Camp.',
    '984': 'Playa del Carmen, Q. Roo',
    '993': 'Villahermosa, Tab.',
    '998': 'Cancún, Q. Roo',
    '999': 'Mérida, Yuc.',
  };

  static const Map<String, String> _usaAreaCodes = {
    '201': 'Nueva Jersey',
    '202': 'Washington D.C.',
    '206': 'Seattle, WA',
    '210': 'San Antonio, TX',
    '212': 'Nueva York, NY',
    '213': 'Los Ángeles, CA',
    '214': 'Dallas, TX',
    '215': 'Filadelfia, PA',
    '281': 'Houston, TX',
    '303': 'Denver, CO',
    '305': 'Miami, FL',
    '310': 'Los Ángeles, CA',
    '312': 'Chicago, IL',
    '313': 'Detroit, MI',
    '323': 'Los Ángeles, CA',
    '347': 'Nueva York, NY',
    '404': 'Atlanta, GA',
    '407': 'Orlando, FL',
    '408': 'San José, CA',
    '469': 'Dallas, TX',
    '480': 'Phoenix, AZ',
    '503': 'Portland, OR',
    '510': 'Oakland, CA',
    '512': 'Austin, TX',
    '602': 'Phoenix, AZ',
    '617': 'Boston, MA',
    '619': 'San Diego, CA',
    '646': 'Nueva York, NY',
    '650': 'Silicon Valley, CA',
    '702': 'Las Vegas, NV',
    '713': 'Houston, TX',
    '714': 'Orange County, CA',
    '718': 'Nueva York, NY',
    '786': 'Miami, FL',
    '805': 'Santa Bárbara, CA',
    '813': 'Tampa, FL',
    '818': 'Los Ángeles, CA',
    '832': 'Houston, TX',
    '915': 'El Paso, TX',
    '917': 'Nueva York, NY',
    '956': 'McAllen / Laredo, TX',
    '972': 'Dallas, TX',
  };

  static const Map<String, String> _canadaAreaCodes = {
    '403': 'Calgary, AB',
    '416': 'Toronto, ON',
    '437': 'Toronto, ON',
    '514': 'Montreal, QC',
    '604': 'Vancouver, BC',
    '613': 'Ottawa, ON',
    '647': 'Toronto, ON',
    '778': 'Vancouver, BC',
    '905': 'Ontario',
  };

  static const Map<String, String> _intl3CountryCodes = {
    '502': 'Guatemala',
    '503': 'El Salvador',
    '504': 'Honduras',
    '505': 'Nicaragua',
    '506': 'Costa Rica',
    '507': 'Panamá',
    '591': 'Bolivia',
    '593': 'Ecuador',
    '595': 'Paraguay',
    '598': 'Uruguay',
    '351': 'Portugal',
    '353': 'Irlanda',
    '358': 'Finlandia',
  };

  static const Map<String, String> _intl2CountryCodes = {
    '34': 'España',
    '54': 'Argentina',
    '57': 'Colombia',
    '51': 'Perú',
    '58': 'Venezuela',
    '44': 'Reino Unido',
    '49': 'Alemania',
    '39': 'Italia',
    '82': 'Corea del Sur',
    '86': 'China',
    '61': 'Australia',
    '41': 'Suiza',
    '31': 'Países Bajos',
    '32': 'Bélgica',
    '43': 'Austria',
    '45': 'Dinamarca',
    '46': 'Suecia',
    '47': 'Noruega',
    '48': 'Polonia',
    '30': 'Grecia',
  };

  /// Detecta automáticamente la LADA / clave telefónica del país y región
  /// según los dígitos iniciales del teléfono ingresado.
  static LadaDetectionResult? detectLadaFromPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 2) return null;

    final p2 = digits.substring(0, 2);
    if (p2 == '55' || p2 == '56') {
      return LadaDetectionResult(
        lada: 52,
        country: 'México',
        region: 'CDMX y Área Metropolitana',
        displayLabel: '+52 México — LADA $p2 (CDMX y Área Metropolitana)',
      );
    }
    if (p2 == '33') {
      return const LadaDetectionResult(
        lada: 52,
        country: 'México',
        region: 'Guadalajara, Jalisco',
        displayLabel: '+52 México — LADA 33 (Guadalajara, Jalisco)',
      );
    }
    if (p2 == '81') {
      return const LadaDetectionResult(
        lada: 52,
        country: 'México',
        region: 'Monterrey, Nuevo León',
        displayLabel: '+52 México — LADA 81 (Monterrey, Nuevo León)',
      );
    }
    if (p2 == '52') {
      return const LadaDetectionResult(
        lada: 52,
        country: 'México',
        region: 'Nacional',
        displayLabel: '+52 México — Clave Nacional',
      );
    }

    if (digits.length >= 3) {
      final p3 = digits.substring(0, 3);
      final mxCity = _mexicoLada3Digits[p3];
      if (mxCity != null) {
        return LadaDetectionResult(
          lada: 52,
          country: 'México',
          region: mxCity,
          displayLabel: '+52 México — LADA $p3 ($mxCity)',
        );
      }
      final usCity = _usaAreaCodes[p3];
      if (usCity != null) {
        return LadaDetectionResult(
          lada: 1,
          country: 'Estados Unidos',
          region: usCity,
          displayLabel: '+1 Estados Unidos — Área $p3 ($usCity)',
        );
      }
      final caCity = _canadaAreaCodes[p3];
      if (caCity != null) {
        return LadaDetectionResult(
          lada: 1,
          country: 'Canadá',
          region: caCity,
          displayLabel: '+1 Canadá — Área $p3 ($caCity)',
        );
      }
      final intl3 = _intl3CountryCodes[p3];
      if (intl3 != null) {
        return LadaDetectionResult(
          lada: int.parse(p3),
          country: intl3,
          region: intl3,
          displayLabel: '+$p3 $intl3',
        );
      }
    }

    final intl2 = _intl2CountryCodes[p2];
    if (intl2 != null) {
      return LadaDetectionResult(
        lada: int.parse(p2),
        country: intl2,
        region: intl2,
        displayLabel: '+$p2 $intl2',
      );
    }

    if (digits.startsWith('1')) {
      return const LadaDetectionResult(
        lada: 1,
        country: 'Estados Unidos',
        region: 'Internacional +1',
        displayLabel: '+1 Estados Unidos',
      );
    }

    final prefix = digits.length >= 3 ? digits.substring(0, 3) : p2;
    return LadaDetectionResult(
      lada: 52,
      country: 'México',
      region: 'México',
      displayLabel: '+52 México — LADA $prefix',
    );
  }
}

/// Resultado de detección automática de LADA por prefijo telefónico.
class LadaDetectionResult {
  final int lada;
  final String country;
  final String region;
  final String displayLabel;

  const LadaDetectionResult({
    required this.lada,
    required this.country,
    required this.region,
    required this.displayLabel,
  });
}

/// Opción de catálogo para rango de ingreso mensual en incrementos de $5,000 MXN.
class IncomeRangeOption {
  final String label;
  final double amount;

  const IncomeRangeOption({required this.label, required this.amount});
}

/// Resultado de autocompletado geográfico por Código Postal.
class PostalCodeLookupResult {
  final String estado;
  final String municipio;
  final List<String> colonias;
  final bool fromOnlineApi;

  const PostalCodeLookupResult({
    required this.estado,
    required this.municipio,
    required this.colonias,
    this.fromOnlineApi = false,
  });
}

class _CpRangeRule {
  final int start;
  final int end;
  final String estado;
  final String municipio;

  const _CpRangeRule(this.start, this.end, this.estado, this.municipio);
}
