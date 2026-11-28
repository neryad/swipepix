// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'SwipePix';

  @override
  String get welcome => 'Haz espacio para lo que importa';

  @override
  String get intro =>
      'Empieza conectando tu galería. Tus fotos y videos permanecen en tu dispositivo; SwipePix nunca los sube.';

  @override
  String get safety =>
      'Tú tienes el control. El swipe solo marcará elementos. Borrar requerirá una revisión y confirmación aparte.';

  @override
  String get connect => 'Explorar mi galería';

  @override
  String get gallery => 'Tu galería';

  @override
  String get recentPhotos => 'Medios recientes';

  @override
  String photoSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
      zero: 'Sin medios todavía',
    );
    return '$_temp0';
  }

  @override
  String get permissionIntro =>
      'Permite el acceso para ver tu galería. Puedes compartir solo las fotos y videos que elijas.';

  @override
  String get allow => 'Permitir acceso a fotos y videos';

  @override
  String get settings => 'Ajustes';

  @override
  String get openSettings => 'Abrir ajustes del dispositivo';

  @override
  String get limited => 'Solo fotos y videos seleccionados';

  @override
  String get authorized => 'Acceso completo a fotos y videos';

  @override
  String get denied =>
      'El acceso a fotos y videos está denegado. Puedes reintentarlo o cambiarlo en los ajustes del dispositivo.';

  @override
  String get restricted =>
      'El acceso a fotos y videos está restringido por este dispositivo.';

  @override
  String get unsupported =>
      'Abre SwipePix en Android o iOS para acceder a tu galería.';

  @override
  String get manage => 'Cambiar medios seleccionados';

  @override
  String get empty =>
      'No hay fotos ni videos accesibles. Si el acceso es limitado, prueba seleccionando más medios.';

  @override
  String get error =>
      'No se pudo cargar tu galería. Revisa el acceso y vuelve a intentarlo.';

  @override
  String get retry => 'Reintentar';

  @override
  String get refresh => 'Actualizar galería';

  @override
  String get more => 'Cargar más medios';

  @override
  String get loadingMorePhotos => 'Cargando más medios…';

  @override
  String get language => 'Idioma';

  @override
  String get system => 'Según el sistema';

  @override
  String get theme => 'Apariencia';

  @override
  String get light => 'Claro';

  @override
  String get dark => 'Oscuro';

  @override
  String get thumbnailError => 'Vista previa no disponible';

  @override
  String get photo => 'Foto';

  @override
  String get startCleanup => 'Empezar a revisar';

  @override
  String get quickCleanup => 'Limpieza rápida';

  @override
  String get allPhotos => 'Todos';

  @override
  String get largePhotos => 'Archivos grandes';

  @override
  String get oldestPhotos => 'Antiguos';

  @override
  String get albums => 'Álbumes';

  @override
  String get chooseWhatToClean => 'Elige qué limpiar';

  @override
  String get seeAll => 'Ver todo';

  @override
  String albumPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get noAlbums =>
      'Los álbumes aparecerán aquí cuando el dispositivo los comparta.';

  @override
  String get albumNotFound => 'Este álbum ya no está disponible.';

  @override
  String get startAlbumCleanup => 'Limpiar este álbum';

  @override
  String reviewedShort(int current, int total) {
    return '$current de $total revisadas';
  }

  @override
  String get cleanupTitle => 'Revisar medios';

  @override
  String get swipeHint => 'Izquierda para eliminar · derecha para conservar';

  @override
  String get mark => 'Marcar';

  @override
  String get keep => 'Conservar';

  @override
  String get deleteAction => 'Eliminar';

  @override
  String get deleteOverlay => 'ELIMINAR';

  @override
  String get keepOverlay => 'CONSERVAR';

  @override
  String photoMetadata(String date, String size) {
    return '$date  •  $size';
  }

  @override
  String get undo => 'Deshacer';

  @override
  String reviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String cleanupProgressSummary(int reviewed, int remaining, int marked) {
    return 'Revisadas: $reviewed · Pendientes: $remaining · Marcadas: $marked';
  }

  @override
  String markedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcadas',
      one: '1 marcada',
      zero: 'Ninguna marcada',
    );
    return '$_temp0';
  }

  @override
  String get reviewMarked => 'Revisar elementos';

  @override
  String get sessionComplete => 'Terminaste esta ronda';

  @override
  String get sessionCompleteBody =>
      'Revisa los elementos marcados antes de decidir si quieres borrarlos.';

  @override
  String get nothingMarked => 'No marcaste nada para borrar.';

  @override
  String get continueNextBatch => 'Continuar con el siguiente lote';

  @override
  String get loadingNextBatch => 'Buscando más medios…';

  @override
  String get noMorePhotos => 'No hay más elementos nuevos para revisar';

  @override
  String get loadNextBatchFailed =>
      'No se pudieron cargar más fotos. Reintentar.';

  @override
  String get backToGallery => 'Volver a la galería';

  @override
  String get discardSelectionTitle => '¿Descartar la selección?';

  @override
  String discardSelectionBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tienes $count elementos marcados para borrar.',
      one: 'Tienes 1 elemento marcado para borrar.',
    );
    return '$_temp0';
  }

  @override
  String get reviewSelection => 'Revisar';

  @override
  String get discardSelection => 'Descartar';

  @override
  String get deleteReviewTitle => 'Revisión antes de borrar';

  @override
  String get deleteReviewSafety =>
      'Estos elementos todavía no se han borrado. Quita cualquiera que quieras conservar.';

  @override
  String get removeFromDelete => 'Conservar este elemento';

  @override
  String deleteReviewedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Borrar $count elementos revisados',
      one: 'Borrar 1 elemento revisado',
    );
    return '$_temp0';
  }

  @override
  String get deleting => 'Esperando confirmación del sistema…';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String deleteSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se borraron $count elementos',
      one: 'Se borró 1 elemento',
    );
    return '$_temp0.';
  }

  @override
  String get deletePartial =>
      'Algunos elementos no se borraron o se canceló la confirmación. Siguen en la lista.';

  @override
  String get previewUnavailable => 'No se pudo cargar este elemento.';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get newestFirst => 'Más recientes';

  @override
  String get oldestFirst => 'Más antiguas';

  @override
  String get largestFirst => 'Mayor tamaño';

  @override
  String get calculatingSizes => 'Calculando tamaños de la galería…';

  @override
  String get continueCleanup => 'Continuar limpieza';

  @override
  String get sessionUnavailable =>
      'No se pudo recuperar la sesión. Revisa el permiso de galería.';

  @override
  String get startNewCleanup => 'Empezar una limpieza nueva';

  @override
  String get replaceSessionTitle => '¿Reemplazar la sesión guardada?';

  @override
  String get replaceSessionBody =>
      'Se perderá el progreso y los elementos marcados de la sesión anterior. Nada se borrará.';

  @override
  String get viewIntroduction => 'Ver introducción';

  @override
  String get youWillFree => 'Liberarás aproximadamente:';

  @override
  String get about => 'Acerca de';

  @override
  String get version => 'Versión';

  @override
  String get swipeToOrganize => 'Desliza para organizar';

  @override
  String get skip => 'Omitir';

  @override
  String get aboutSwipePix => 'Acerca de SwipePix';

  @override
  String get aboutSwipePixBody =>
      'SwipePix te ayuda a revisar tu galería de fotos y videos de forma rápida y segura. Los medios permanecen en tu dispositivo, y deslizar solo marca elementos para revisión. Nada se borra hasta que lo confirmas.';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get privacyPolicyBody =>
      'SwipePix está diseñada como una herramienta local para revisar fotos y videos. La app solicita acceso a tu galería solo para mostrar fotos y videos, crear sesiones de revisión, calcular metadatos de tamaño cuando estén disponibles y pedir al sistema operativo del dispositivo que borre elementos seleccionados después de tu confirmación.\n\nSwipePix no sube fotos ni videos. SwipePix no vende ni comparte tus fotos ni videos. En la app de producción actual, SwipePix no usa SDKs de publicidad, SDKs de analítica, píxeles de rastreo, SDKs de reportes de fallos, cuentas ni almacenamiento en la nube.\n\nLos datos guardados en este dispositivo pueden incluir tu idioma, apariencia, preferencia de orden, estado del onboarding, progreso de la sesión de limpieza, identificadores de medios necesarios para reanudar una sesión y metadatos limitados como fechas, duraciones o tamaños de archivo. Estos datos se guardan localmente en el almacenamiento de la app del dispositivo y se usan solo para la funcionalidad de la app.\n\nLos servicios de la plataforma pueden procesar el permiso de galería, el acceso limitado a medios seleccionados y la confirmación de borrado según el comportamiento del sistema de Apple o Google/Android. Si tu dispositivo usa servicios como iCloud Photos o Google Photos, esos servicios dependen del proveedor del dispositivo o de la cuenta, no de SwipePix.\n\nSwipePix no recopila intencionalmente información personal de menores y no está dirigida a menores.\n\nCopias de seguridad. Si usas copias de seguridad del dispositivo (por ejemplo iCloud o las de Google), el sistema operativo puede incluir los datos locales de esta app. Eso lo controlan la plataforma y los ajustes de tu cuenta, no SwipePix. Tus fotos y videos nunca forman parte de ninguna subida hecha por SwipePix.\n\nOpciones de privacidad: puedes revocar o limitar el acceso a la galería desde los ajustes del dispositivo. Puedes eliminar los datos locales borrando la app de tu dispositivo. Si la app agrega analítica, cuentas, sincronización en la nube, anuncios, pagos o cualquier procesamiento fuera del dispositivo, esta política y las declaraciones de privacidad de las tiendas deben actualizarse antes del lanzamiento.\n\nResponsable y contacto. SwipePix es publicada por Dayern Gomez (que opera bajo la marca Neryad), República Dominicana. Para consultas o solicitudes de privacidad, escribe a neryadg@gmail.com. Como SwipePix no recopila tus datos personales en ningún servidor, no hay datos en poder del desarrollador que acceder, corregir o eliminar. Esta política busca ser coherente con la Ley 172-13 de la República Dominicana sobre protección de datos personales y con los requisitos de privacidad de las tiendas.';

  @override
  String get termsConditions => 'Términos y condiciones';

  @override
  String get termsConditionsBody =>
      'Estos Términos regulan tu uso de SwipePix. Si no estás de acuerdo, no uses la app.\n\nServicio. SwipePix te ayuda a revisar fotos y videos en tu propio dispositivo. Deslizar a la izquierda solo marca un elemento para revisión de borrado. Los elementos no se borran hasta que revisas los elementos marcados y solicitas al sistema operativo del dispositivo que los borre. El sistema puede mostrar una confirmación adicional.\n\nTu responsabilidad y el borrado permanente. Borrar fotos o videos con SwipePix pide a tu dispositivo que los elimine, y esto puede ser permanente. Según tu dispositivo, los elementos pueden ir o no a una carpeta de eliminados recientemente, y la recuperación no está garantizada. Tú eres responsable de decidir qué conservar o borrar y de mantener copias de seguridad de lo importante antes de usar las funciones de limpieza. Revisa siempre los elementos marcados antes de confirmar.\n\nSin asesoría profesional. SwipePix se ofrece como herramienta utilitaria y no brinda asesoría legal, de gestión de almacenamiento, archivo, seguridad ni otro tipo de asesoría profesional.\n\nUso permitido. Puedes usar SwipePix solo con fines legales y solo con fotos y videos a los que tienes derecho de acceder y gestionar. No puedes intentar aplicar ingeniería inversa, abusar, interrumpir o usar indebidamente la app o servicios relacionados.\n\nPrivacidad. La Política de privacidad explica qué datos se procesan y guardan. En la app de producción actual, SwipePix está pensada para procesar fotos y videos localmente y no subirlos, venderlos ni compartirlos.\n\nDescargo. SwipePix se ofrece “tal cual” y “según disponibilidad”, sin garantías de ningún tipo en la máxima medida permitida por la ley. No garantizamos que la app funcionará sin interrupciones, sin errores o que será compatible con todos los dispositivos, configuraciones de galería o versiones del sistema operativo.\n\nLimitación de responsabilidad. En la máxima medida permitida por la ley, SwipePix y su desarrollador no serán responsables por daños indirectos, incidentales, especiales, consecuentes, ejemplares o punitivos, ni por pérdida de datos, pérdida de fotos, pérdida de ganancias o interrupción de negocio que surja de o se relacione con tu uso de la app.\n\nLey aplicable. Estos Términos se rigen por las leyes de la República Dominicana. Cualquier disputa se someterá a los tribunales competentes de Santo Domingo, sin perjuicio de los derechos de consumidor que no puedan renunciarse según la ley de tu país.\n\nCambios. Podemos actualizar estos Términos. Cuando ocurra, cambiará la fecha de \"Última actualización\" y la nueva versión estará disponible en la app y en nuestra página pública de Términos. Seguir usando SwipePix después de un cambio implica que lo aceptas.\n\nContacto. Dayern Gomez (marca: Neryad), neryadg@gmail.com.';

  @override
  String get legalUpdated => 'Última actualización: 28 de noviembre de 2026';

  @override
  String get video => 'Video';

  @override
  String get media => 'Medio';

  @override
  String get videoPreviewTitle => 'Vista previa de video';

  @override
  String get loadingVideo => 'Cargando video…';

  @override
  String get videoPreviewUnavailable => 'No se pudo reproducir este video.';

  @override
  String get emptyCleanupSessionTitle => 'Sin sesión de limpieza';

  @override
  String get emptyCleanupSessionBody =>
      'Inicia una limpieza desde tu biblioteca para revisar fotos y videos.';

  @override
  String get muteVideo => 'Silenciar';

  @override
  String get unmuteVideo => 'Activar sonido';

  @override
  String get storageDegradedWarning =>
      'No se pueden guardar tus preferencias ni tu sesión en este dispositivo.';

  @override
  String get nothingWasDeleted =>
      'No se borró nada. El sistema canceló o falló; las fotos siguen marcadas.';
}
