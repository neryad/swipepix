# Segunda auditoría — SwipePix (sitchv)

- **Fecha:** 2026-11-28
- **Alcance:** auditoría de solo lectura (sin modificar archivos de proyecto, sin commits). Este reporte se creó como archivo de entrega solicitado.
- **Base comparada:** `a3d7be5..HEAD` (rama `sitchv`)
- **HEAD:** `6afe684 fix(ui): remove misleading See all from quick cleanup`

## Parte 1 — Estado del repositorio

### 1. Git status / log / diff

**`git status --short`**: vacío (sin archivos sin commitear).

**`git log --oneline a3d7be5..HEAD`** (48 commits):
```text
6afe684 fix(ui): remove misleading See all from quick cleanup
9cc5a0e fix(ui): video sheet layout and muted playback
76a8580 fix(ui): handle large text scaling
ffbf0f1 fix(ui): navigation affordances and empty states
9c31f4f fix(a11y): mark photo tiles as buttons
9ee1978 fix(cleanup): initialize cached state from the decoded session
14f3cfb chore: refresh pubspec.lock after removing cupertino_icons
b6595d6 feat(gallery): open photos full screen with zoom
6098337 fix(cleanup): persist restore atomically and avoid stray progress writes
4ba8d56 fix(a11y): touch targets and semantics
16175cb docs: update README and changelog for current behavior
68d26f6 ci: add analyze and test workflow
6edbc4b build(android): read release signing from key.properties
af689cb chore(lints): enable strict analysis options
3c022ec chore(l10n): remove unused strings
20f330d chore: remove unused dependency, dead code and tracked generated files
7b2d9ba docs(changelog): cierre fase 2
bf1ac1e perf(gallery): load album metadata in parallel batches
9afb459 perf(cleanup): render swipe card image once
bc9a163 refactor(tests): improve readability of deleteMedia cache invalidation test
09ba655 fix(cleanup): surface next-batch load errors with retry
1d22afe fix(cleanup): base next-batch availability on the session source
271d7cd fix(gallery): paginate album detail by offset
7519234 perf(gallery): cache size index per album and share in-flight builds
a8a5545 docs(changelog): fase 2 punto 3b
e5e87df perf(cleanup): debounce progress persistence with safe flushes
3df1b07 fix(cleanup): streamline state updates and formatting in gallery controller and tests
2ba97e9 fix(cleanup): keep media and progress consistent after next batch
0fa6be9 fix(cleanup): discard inconsistent persisted sessions
efcbe74 docs(changelog): fase 2 punto 3a-fix
f3a45c3 fix(cleanup): persist media list after deletion
04e7e04 fix(cleanup): keep v1 session until migration writes succeed
f5cb0a8 docs(changelog): fase 2 punto 3
d7a17f2 refactor(cleanup): split session persistence into media and progress keys
c71a7dd docs(changelog): fase 2 punto 2
8e3a2d4 fix(gallery): guard refreshIfChanged against errors and concurrent loads
b240c8a test(gallery): cover refresh invalidation and error preservation
9128a22 feat(gallery): invalidate thumbnails only on access change
c0098f7 feat(gallery): add refreshIfChanged for resumed lifecycle
d71e794 test(state): cover transient flag resets
c08b8cd docs(changelog): fase 2 punto 1
5d12eb7 fix(state): replace manual state copies with copyWith
056f4f9 docs(changelog): fase 1
9963bd9 fix(cleanup): ignore swipes while restore is running
11ca303 fix(gallery): refresh album providers after deletion
f8ec223 fix(cleanup): clamp negative saved session index
ad7a6ab fix(cleanup): confirm before discarding a marked selection
650087b fix(gallery): paginate by absolute offset after deletions
282ecd8 fix(cleanup): avoid deck crash on short viewports
```

**`git diff --stat a3d7be5..HEAD`**: 42 files changed, 4123 insertions(+), 992 deletions(-) (incluye `.github/workflows/ci.yml`, `analysis_options.yaml`, Android signing, l10n, cleanup/gallery/controller/repo/presentation, tests y docs).

### 2. Checks ejecutados

| Check | Resultado | Evidencia |
|---|---|---|
| `dart format --output=none --set-exit-if-changed .` | **FALLA** | Reportó `Changed test/media_photo_preview_test.dart` / `Formatted 37 files (1 changed) in 0.25 seconds`. `git status --short` quedó limpio (con `--output=none` no escribe). |
| `flutter analyze` | **OK** | `No issues found! (ran in 1.9s)` |
| `flutter test` | **OK** | `121 tests passed` (`00:03 +121: All tests passed!`) |
| `flutter build apk --debug` | **OK** | `✓ Built build/app/outputs/flutter-apk/app-debug.apk` (16.1s). Warning: `photo_manager` aplica KGP; Flutter avisa migración futura a Built-in Kotlin. |

### 3. Commits que tocan `lib/` con mensaje `test()`, `docs()` o `chore()` (posibles mal etiquetados)

36 commits tocan `lib/`. De los solicitados (`test/docs/chore`):

| Commit | Tipo | Cambio en `lib/` | Observación |
|---|---|---|---|
| `3c022ec` | `chore(l10n)` | Elimina 15 claves ARB no usadas y regenera `app_localizations*.dart`. | Cambio de recursos/localización en `lib/l10n`; no lógica de dominio. |
| `20f330d` | `chore` | Elimina código muerto en `album_screen.dart` (`AlbumCover`, `albumSubtitle`, `mediaSizeLabel`). | Cambio de producción (remoción de código). |
| `d71e794` | `test(state)` | Además de tests, modifica `lib/features/gallery/application/gallery_controller.dart` quitando `photos: const [], hasMore: false,` en refresh. | **Mislabeled/mixto**: incluye cambio de comportamiento de producción. |

Otros notables (fuera de la categoría exacta): `68d26f6` (`ci:`) reformatea archivos en `lib/` sin cambio funcional intencional; `bc9a163` (`refactor(tests)`) modifica encadenamiento de future en `device_gallery_repository.dart` (producción).

### 4. Sin commitear / CHANGELOG

- **Sin commitear:** no.
- **CHANGELOG vs commits de lib:** `CHANGELOG.md` cubre varias fases/fixes, pero **no** tiene una línea 1:1 por cada commit que toca `lib/`. Hay 36 commits de lib; el changelog agrupa por fase y omite líneas individuales para varios commits recientes de UI/a11y/fix (p. ej. `4ba8d56`, `6098337`, `9ee1978`, `b6595d6`, `9c31f4f`, `ffbf0f1`, `76a8580`, `9cc5a0e`, `6afe684`, `3c022ec`, `20f330d`, `68d26f6`, `6edbc4b`, `af689cb`). **No verificado como cobertura completa 1:1**; verificación por inspección del changelog actual.


## Parte 2 — Tabla de hallazgos originales (best-effort, verificado en código)

> **Nota de método:** Las definiciones textuales originales B1-B15/U1-U10/P1-P9/S1-S7/Q1-Q14 no están en el repo ni en el contexto completo. Mapeé por evidencia: commits, CHANGELOG, y lectura de código actual. Donde no pude mapear con certeza, marco **NO VERIFICADO**. "Cerrado" significa evidencia en código/test actual; "Parcial" significa mitigado pero con hueco residual.

### B1–B15 (bugs)

| ID | Estado | Commit(s) evidencia | Evidencia (archivo:línea / test) | Notas |
|---|---|---|---|---|
| B1 | **CERRADO** | `282ecd8` | `lib/features/cleanup/presentation/cleanup_screen.dart` usa `LayoutBuilder`/`ConstrainedBox` para deck; `test/cleanup_layout_test.dart` "cleanup deck stays within a short viewport". | Crash de deck en viewports cortos. |
| B2 | **NO VERIFICADO** | — | — | Definición original no disponible; no hallé referencia explícita. |
| B3 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B4 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B5 | **CERRADO** | `ad7a6ab` | `cleanup_screen.dart:139+` define `_DiscardAction`, diálogo `l.discardSelectionTitle/Body`, botón discard; `_confirmDiscardMarkedSelection` llamado desde back. | Confirmación antes de descartar selección marcada. |
| B6 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B7 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B8 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B9 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B10 | **CERRADO** | `f8ec223` | `cleanup_controller.dart` `start()`/restore clamp index `clamp(0, photos.length)`; tests "clamped instead of dropping the session" / negative index en `test/cleanup_controller_test.dart`. | Índice guardado negativo. |
| B11 | **CERRADO** | `9cc5a0e` | `media_video_preview.dart:82-110` usa `LayoutBuilder`+`ConstrainedBox` con `maxHeight` 70% pantalla; `test/ui_4_4b_test.dart` 800x300 sin overflow. | Video sheet layout/overflow. |
| B12 | **NO VERIFICADO** | — | — | Definición original no disponible. |
| B13 | **CERRADO** | `11ca303` | `gallery_controller.dart:345-349` `removeDeleted` invalida `thumbnailProvider(id)`, `mediaPreviewProvider(id)`, `galleryAlbumsProvider`, `galleryAlbumProvider`, `galleryAlbumPhotosProvider`; `test/gallery_controller_test.dart` cubre invalidación tras borrado. | Álbumes/stale metadata tras borrado. |
| B14 | **CERRADO** | `5d12eb7`, `d71e794` | `gallery_controller.dart` `selectSort` usa `copyWith(...)` preservando `photos/totalMediaCount`; `refresh` mantiene estado en busy; commit body d71e794 menciona B14. Tests en `gallery_controller_test.dart`. | selectSort/refresh perdían estado. |
| B15 | **NO VERIFICADO** | — | — | Definición original no disponible. |

**Cerrados adicionales observados (no mapeados a B-ID sin definición):** paginación por offset absoluto `650087b` (`pageFrom/albumPageFrom` en `gallery_repository.dart`, repo/controller); ignore swipes durante restore `9963bd9` (`cleanup_controller.dart` guards `restoring` en `_decide/undo/unmark`, `cleanup_screen.dart` bloquea taps); persistencia split+debounce+consistencia `d7a17f2`,`e5e87df`,`0fa6be9`,`2ba97e9`,`f3a45c3`,`6098337`,`9ee1978`.

### U1–U10 (UI/UX)

| ID | Estado | Commit(s) evidencia | Evidencia | Notas |
|---|---|---|---|---|
| U1 | **CERRADO** | `b6595d6` | `media_photo_preview.dart` (InteractiveViewer, fondo negro, close tooltip, carga/error null); `gallery_screen.dart` MediaTile abre foto; `test/media_photo_preview_test.dart`. | Foto full-screen con zoom. |
| U2 | **PARCIAL** | `ffbf0f1`, `6afe684` | "See all" Quick cleanup eliminado (`gallery_screen.dart` `_QuickCleanup` solo título); Albums conserva `TextButton` a `/albums`. `test/ui_4_3_test.dart` actualizado. | El comportamiento actual difiere del U2 original descrito en sesión; queda coherente con última instrucción. |
| U3 | **CERRADO** | `ffbf0f1` | `_EmptySession` usa `AppEmptyState` con `emptyCleanupSessionTitle/Body`, acción back (`cleanup_screen.dart:1405-1418`). `test/ui_4_3_test.dart`. | Sesión vacía. |
| U4 | **CERRADO** | `ffbf0f1` | `delete_review_screen.dart` sin `chevron_right_rounded`; `test/ui_4_3_test.dart`. | Chevron falso eliminado. |
| U5 | **NO VERIFICADO** | — | — | No mapeado. |
| U6 | **CERRADO** | `ffbf0f1` | `settings_screen.dart:133-190` bottom sheets idioma/tema con `trailing: check_rounded` en opción activa. `test/ui_4_3_test.dart`. | Check activo. |
| U7 | **CERRADO** | `ffbf0f1` | `welcome_screen.dart` un solo `FilledButton` `l.connect`; sin Skip. `test/ui_4_3_test.dart`. | Onboarding CTA único. |
| U8 | **NO VERIFICADO** | — | — | No mapeado. |
| U9 | **CERRADO** | `ffbf0f1` | `gallery_screen.dart:200-209` muestra `AppEmptyState` cuando `access == GalleryAccess.unsupported` con `l.unsupported`. `test/ui_4_3_test.dart`. | Estado unsupported. |
| U10 | **PARCIAL** | `9cc5a0e` | `media_video_preview.dart:173-176` `setVolume(0.0)`; botón toggle con `muteVideo/unmuteVideo`. `test/ui_4_4b_test.dart` cubre overflow, **no** cubre mute toggle por limitación de platform channel en test. | Implementado, test de mute no automatizado. |

### P1–P9 (performance)

| ID | Estado | Commit(s) evidencia | Evidencia | Notas |
|---|---|---|---|---|
| P1 | **NO VERIFICADO** | — | — | No mapeado. |
| P2 | **CERRADO** | `7519234` | `device_gallery_repository.dart` `_largestCache/_largestInFlight`, `_albumSizeCaches/_albumInFlight`; invalidación en `deleteMedia/manageLimited`. `device_gallery_repository_test.dart`. | Cache size index + in-flight. |
| P3 | **CERRADO** | `271d7cd` | `album_screen.dart` `AlbumPhotosNotifier` paginación por offset, dedupe por id, `loadMore`; `gallery_controller.dart` family provider. | Paginación álbum por offset. |
| P4 | **CERRADO** | `bf1ac1e` | `device_gallery_repository.dart:albums()` batchSize=6, `Future.wait`, preserva orden, try/catch por álbum, respeta limit. | Carga metadata álbum en paralelo. |
| P5 | **CERRADO** | `9afb459` | `cleanup_screen.dart` `_MediaCard` usa una sola `Image.memory` con fondo `palette.photoScrim`/gradient, no doble imagen. | Render tarjeta una vez. |
| P6 | **NO VERIFICADO** | — | — | No mapeado. |
| P7 | **NO VERIFICADO** | — | — | No mapeado. |
| P8 | **NO VERIFICADO** | — | — | No mapeado. |
| P9 | **NO VERIFICADO** | — | — | No mapeado. |

### S1–S7 (seguridad/release)

| ID | Estado | Commit(s) evidencia | Evidencia | Notas |
|---|---|---|---|---|
| S1 | **CERRADO** | `6edbc4b` | `android/app/build.gradle.kts` lee `android/key.properties` si existe, crea signingConfig release; fallback a debug si no existe. `.gitignore` ignora `/android/key.properties`, `*.jks`, `*.keystore`. README documenta keytool/key.properties. | Firma release configurable. |
| S2 | **PARCIAL** | `68d26f6` | `.github/workflows/ci.yml` existe con Flutter 3.44.2, pub get, gen-l10n, format check, analyze, test. | CI presente; `format --set-exit-if-changed` falla actualmente por `test/media_photo_preview_test.dart` (ver Parte 1). |
| S3 | **NO VERIFICADO** | — | — | No mapeado. |
| S4 | **NO VERIFICADO** | — | — | No mapeado. |
| S5 | **PARCIAL** | — | AndroidManifest tiene permisos lectura media/visual selected; `READ_MEDIA_IMAGES/VIDEO`. Info.plist tiene `NSPhotoLibraryUsageDescription` + InfoPlist.strings EN/ES. | Ver Parte 4 para matriz Android 9/10/11+ borrado y cumplimiento exacto. |
| S6 | **NO VERIFICADO** | — | — | No mapeado. |
| S7 | **NO VERIFICADO** | — | — | No mapeado. |

### Q1–Q14 (calidad)

| ID | Estado | Commit(s) evidencia | Evidencia | Notas |
|---|---|---|---|---|
| Q1 | **NO VERIFICADO** | — | — | No mapeado. |
| Q2 | **CERRADO** | `5d12eb7` | `GalleryState.copyWith`/`CleanupState.copyWith` implementados; controllers usan copyWith. | Reduce copias manuales. |
| Q3 | **CERRADO** | `af689cb` | `analysis_options.yaml` habilita `strict-casts`, `strict-raw-types`, `always_declare_return_types`, `prefer_final_locals`. `flutter analyze` limpio. | Lints más estrictos. |
| Q4 | **PARCIAL** | `3c022ec`, `16175cb` | 15 claves l10n no usadas eliminadas; README/changelog actualizados. | Quedan posibles issues de cobertura i18n/legal (ver Parte 3/4). |
| Q5 | **NO VERIFICADO** | — | — | No mapeado. |
| Q6 | **NO VERIFICADO** | — | — | No mapeado. |
| Q7 | **NO VERIFICADO** | — | — | No mapeado. |
| Q8 | **NO VERIFICADO** | — | — | No mapeado. |
| Q9 | **NO VERIFICADO** | — | — | No mapeado. |
| Q10 | **NO VERIFICADO** | — | — | No mapeado. |
| Q11 | **NO VERIFICADO** | — | — | No mapeado. |
| Q12 | **NO VERIFICADO** | — | — | No mapeado. |
| Q13 | **NO VERIFICADO** | — | — | No mapeado. |
| Q14 | **NO VERIFICADO** | — | — | No mapeado. |


## Parte 3 — Problemas NUEVOS / regresiones / riesgos encontrados

### 3.1 Hallazgos de alta relevancia

| Severidad | Hallazgo | Evidencia | Riesgo / nota |
|---|---|---|---|
| **Alta** | `dart format --output=none --set-exit-if-changed .` falla por `test/media_photo_preview_test.dart` | Ejecución real: `Changed test/media_photo_preview_test.dart`, `Formatted 37 files (1 changed)`. `git status` limpio (no escribió con `--output=none`). | CI (`.github/workflows/ci.yml` tiene el mismo check) fallará en push/PR hasta formatear el archivo. |
| **Media** | `manageLimited()` puede dejar álbumes/stale UI si access/count no cambian | `gallery_controller.dart:319-333` llama `manageLimited()` y luego `refresh()` sin `manual:true`. `refresh()` invalida `galleryAlbumsProvider` solo si `manual || accessChanged || totalMediaCount != previousCount` (`:244-246`). Repo sí limpia caches (`device_gallery_repository.dart:361-367`). | Tras cambiar selección limitada sin cambio de conteo/acceso, la UI de álbumes puede no refrescarse. Requiere prueba en dispositivo real. |
| **Media** | CHANGELOG no cubre 1:1 commits de `lib/` recientes | 36 commits tocan `lib/`; faltan entradas explícitas para varios commits recientes (4.1-4.4, lints/signing/ci/l10n-cleanup, etc.). | Trazabilidad de release incompleta. |
| **Baja** | `removeDeleted` descuenta `deleted.length` del total, no la intersección real removida | `gallery_controller.dart:350-360` resta `deleted.length` clamp a `totalMediaCount`. | Si hay IDs no presentes o conteo desincronizado, puede desviar el total; normalmente benigno. No verificado con caso real. |
| **Baja** | Cobertura de test incompleta para U10 mute toggle | `test/ui_4_4b_test.dart` cubre overflow 800x300; no hay test widget para "arranca silenciado y botón activa sonido" por dependencia de `VideoPlayerController`/platform channel. | Comportamiento implementado (`media_video_preview.dart:173,201-212`), pero sin automatización. |

### 3.2 cleanup_controller.dart (revisión solicitada)

**Resultado:** no encontré bypass evidente del setter ni escrituras de store fuera de `_writeQueue`.

- **Setter/cached state:** `state` setter sobreescrito (`cleanup_controller.dart:137-141`) asigna `super.state` y `_cachedState`. `build()` decodifica, asigna `_cachedState = initial` y retorna initial (`:144-157`). `discardSession()` asigna `state = CleanupState()` vía setter (`:326`).
- **Store writes en queue:** todas las escrituras/removes a store están dentro de `_writeQueue = _writeQueue.then(...)` (`:327-331,517-521,570-575,582-587,627-634,640-643,784-799,809-813`). No hallé `_store.set/remove` fuera de `_writeQueue`.
- **Debounce/dirty/flush:** `_progressDirty` se setea en `_persistProgress()` (`:542`), se limpia en `_persistAll()`, `_flushProgress()`, `_persistProgressNow()`, `discardSession()`, `_clearStored()` (`:324,328,556-558,565-567,581`). `_flushProgress()` no escribe si no dirty o no session (`:552-559`).
- **Lifecycle:** `didChangeAppLifecycleState` hace flush en paused/inactive/detached (`:159-166`). `ref.onDispose` flush y cancela timer (`:148-153`).
- **Rutas de persistencia:** `start` → `_persistAll`; `_decide/undo/unmark` → `_persistProgress`; `restore` éxito → `_persistAll`, vacío → `discardSession`; `loadNextBatch` éxito → `_persistAll`; `deletePending` con borrados → `_persistAll`, sin borrados/error → `_flushProgress`, completo vacío → `_clearStored`. `discardSession` cancela timer/dirty y encola removes.
- **Migración v1:** `_decodeSession()` migra solo si media/progress faltan y oldRaw existe; parsea antes de escribir; encola escritura de nuevas claves y remueve legacy solo tras `Future.wait(writes)` (`:784-815`). En falla de migración entra a catch y elimina session corrupta/legacy (`:820-826`) — **riesgo aceptado documentado por código anterior**; el commit `04e7e04` intentó "keep v1 session until migration writes succeed" pero la implementación actual elimina en catch. **Verificar intención deseada**.
- **mediaLength check:** descarta si `mediaLength != mediaDecoded.length` (`:625-636`).

**Posible riesgo residual:** `_decodeSession()` captura errores y borra keys en catch (`:820-827`), incluso para errores de I/O inesperados durante lectura/parsing; puede descartar sesión recuperable. Severidad baja/media según política deseada.

### 3.3 gallery_controller.dart

- **refreshIfChanged:** guarda contra busy/loadingMore, captura errores, compara access/count y llama refresh (`:210-225`). OK.
- **Invalidaciones:** cambio de acceso invalida thumbnails; cambio manual/access/count invalida albums; `removeDeleted` invalida thumbnail/mediaPreview por id y providers de álbumes/familia (`:234,244,345-349`). OK.
- **Paginación offset:** usa `pageFrom(0,pageSize,sort)` y `albumPageFrom` con offsets absolutos; loadMore usa `offset = state.photos.length` (`:329+`, repo). OK.
- **manageLimited:** ver 3.1 (posible stale albums si access/count no cambia).

### 3.4 device_gallery_repository.dart

- **Size cache:** `_largestCache/_largestInFlight/_largestCount` y por álbum `_albumSizeCaches/_albumInFlight`; in-flight se limpia en then/catch (`:205-214,245-250`). `deleteMedia` y `manageLimited` limpian caches/in-flight/album cache (`:345-367`). OK.
- **albums() paralelo:** batchSize=6, `Future.wait`, try/catch por álbum devuelve null y se omite, preserva orden, respeta limit. `photoAlbumType == 1` constante con comentario (`:10`). OK.
- **Riesgo menor:** `_albumCache` se invalida en delete/manageLimited pero no en refreshIfChanged del controller; controller invalida provider, no repo cache. Repo cache de álbumes puede servir datos viejos hasta delete/manageLimited. No verificado impacto en UI real.

### 3.5 album_screen.dart

- Reescrita con `AlbumPhotosNotifier` (`NotifierProvider.autoDispose.family`) usando `pageFrom/albumPageFrom` offset, dedupe por id, `loading/loadingMore/hasMore/error` (`gallery_controller.dart:74-137`, `album_screen.dart` usa provider). 
- **No verificado completamente** por lectura exhaustiva de cada línea de UI en esta auditoría, pero tests existentes pasan y la estructura observada soporta paginación/estados.

### 3.6 UI

- **textScaler:** `MediaQuery.withClampedTextScaling(minScaleFactor:1.0,maxScaleFactor:1.3)` en `app.dart:97-101`. Tests `ui_4_4a_test.dart`.
- **Vídeo silenciado:** `setVolume(0.0)` en init, botón toggle (`media_video_preview.dart:173,201-212`).
- **Foto full screen:** `media_photo_preview.dart` con InteractiveViewer, negro, close, carga/error null.
- **B5 confirm discard:** diálogo en `cleanup_screen.dart:139-170`.
- **Empty session:** `_EmptySession` usa `AppEmptyState` (`cleanup_screen.dart:1405-1418`).

### 3.7 Tests

- **Suite:** 121 passing, 0 failing.
- **Formato:** 1 archivo falla `--set-exit-if-changed` (`test/media_photo_preview_test.dart`).
- **Riesgos observados:** tests con timers/lifecycle usan `pump(Duration)`/`pumpAndSettle` en varios casos; no revisé exhaustivamente todos los dispose; `ui_4_4b_test.dart` no cubre mute/unmute. 
- **No hallé evidencia** de tests vacíos/triviales en muestreo, pero **no verificado exhaustivamente** en todos los 121.

### 3.8 l10n

- Claves nuevas agregadas en EN/ES: `close`, `emptyCleanupSessionTitle/Body`, `muteVideo`, `unmuteVideo`, `loadNextBatchFailed` (presentes en ambos ARB por inspección de cambios).
- 15 claves no usadas eliminadas en `3c022ec`.
- **No verificado exhaustivamente**: auditoría completa de claves huérfanas/simetría EN/ES automatizada no ejecutada; `flutter gen-l10n` se ejecutó en flujo y analyze pasa.
- Hardcoded visibles aceptables: `Text('Español')`, `Text('English')` en `settings_screen.dart:149,156` (nombres de idioma).

### 3.9 Dependencias

- `pubspec.yaml` sin `cupertino_icons`; `pubspec.lock` no contiene `cupertino_icons`. Commit `14f3cfb` refrescó lock.
- `flutter pub outdated`: **no ejecutado** en esta auditoría (evité comando de red/largo). **No verificado**.


## Parte 4 — Pendientes de release (solo informe)

### 4.1 photo_manager 3.12.0 — requisitos para BORRAR medios (README local `~/.pub-cache/hosted/pub.dev/photo_manager-3.12.0/README.md`)

**Texto relevante (tal cual):**

#### Android 10 (Q, 29) — líneas 172-210
```md
##### Android 10 (Q, 29)

_If you're not setting your `compileSdkVersion` or `targetSdkVersion` to 29,
you can skip this section._

On Android 10, **Scoped Storage** was introduced,
which causes the origin resource file not directly
inaccessible through it file path.

If your `compileSdkVersion` or `targetSdkVersion` is `29`,
you can consider adding `android:requestLegacyExternalStorage="true"`
to your `AndroidManifest.xml` in order to obtain resources:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.fluttercandies.photo_manager_example">

    <application
        android:label="photo_manager_example"
        android:icon="@mipmap/ic_launcher"
        android:requestLegacyExternalStorage="true">
    </application>
</manifest>
```

**Note: Apps that are using the flag will be rejected from the Google Play.**

This is not a requirement, the plugin can still work with caching files.
But you'll need to control caches on your own, the best practice is to clear file caches
each time when you start your app by calling `PhotoManager.clearFileCache()`.
```

#### Android 13 (API 33) — líneas 952-963
```md
#### Android 13 (API 33) extra configs

When running on Android 13 (API level 33),
the following permissions needs to be added to the manifest
even if your `targetSdkVersion` and `compileSdkVersion` is not `33`:

> Note: `READ_MEDIA_IMAGES` and `READ_MEDIA_VIDEO` are both required whether requesting images or videos.

```xml
<manifest>
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" /> <!-- If you want to read images or videos-->
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" /> <!-- If you want to read videos or images-->
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO" /> <!-- If you want to read audio-->
</manifest>
```
```

#### Android 14 (API 34) — líneas 941-951
```md
#### Android 14 (API 34) extra configs

When running on Android 14 (API level 34),
the following permissions needs to be added to the manifest
even if your `targetSdkVersion` and `compileSdkVersion` is not `34`:

```xml
<manifest>
    <uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />  <!-- If you want to use the limited access feature. -->
</manifest>
```
```

#### Android 12 (API 31) MANAGE_MEDIA (opcional, afecta confirmación de borrado) — líneas 965-993
```md
#### Android 12 (API 31) `MANAGE_MEDIA` (optional)

Android 12 introduced the [`MANAGE_MEDIA`][manage_media_docs] special
permission. When granted, `PhotoManager.editor.deleteWithIds`,
`moveToTrash`, and favorite operations no longer show the system
confirmation dialog on each call, which is useful for gallery / media
management apps that perform bulk operations.
...
Both methods return `false` on iOS/macOS/OpenHarmony and on Android
versions below 12. `READ_MEDIA_*` and `ACCESS_MEDIA_LOCATION` remain
prerequisites — `MANAGE_MEDIA` only suppresses the confirmation dialog.
```

#### Delete entities — líneas 1048-1062
```md
#### Delete entities

**This method will delete the asset completely from your device.
Use it with extra caution.**

```dart
// Deleted IDs will returned, if it fails, the result will be an empty list.
final List<String> result = await PhotoManager.editor.deleteWithIds(
  <String>[entity.id],
);
```
```

**Cumplimiento observado:**

| Plataforma/config | Estado | Evidencia |
|---|---|---|
| AndroidManifest permisos lectura | **OK** | `android/app/src/main/AndroidManifest.xml:2-5` declara `READ_EXTERNAL_STORAGE` maxSdk32, `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED`. |
| Android 13 READ_MEDIA_IMAGES/VIDEO | **OK** | Presentes. Nota: README dice ambos requeridos aunque pidas uno. |
| Android 14 READ_MEDIA_VISUAL_USER_SELECTED | **OK** | Presente. |
| Android 10 requestLegacyExternalStorage | **No aplica/OK** | Manifest no lo incluye; README lo marca opcional y advierte rechazo Play. Para target moderno no es requerido. |
| Android 12 MANAGE_MEDIA | **No configurado (opcional)** | No declarado; no requerido para borrar, solo suprime diálogo de confirmación. |
| iOS Info.plist permiso galería | **OK** | `ios/Runner/Info.plist:5-6` `NSPhotoLibraryUsageDescription`. |
| Android 9 / 11+ borrado específico | **No verificado** | README 3.12.0 no tiene sección explícita "Android 9 delete"; borrado usa `deleteWithIds` y confirmación del sistema según versión. Validar en dispositivos reales. |

### 4.2 Textos placeholder en textos legales

| Archivo:línea | Texto/observación |
|---|---|
| `lib/l10n/app_en.arb:185` | `privacyPolicyBody` contiene: "Before public release, replace this sentence with the legal entity name and a dedicated privacy contact email." |
| `lib/l10n/app_es.arb:185` | `privacyPolicyBody` contiene: "Antes del lanzamiento público, reemplaza esta frase con el nombre de la entidad legal y un correo dedicado de privacidad." |
| `docs/legal/dmca-assessment.md:30` | `Designated Agent: [Name], [Email], [Address].` (borrador DMCA). |
| `docs/legal/privacy-inventory.md:94` | "Replace in-app privacy contact placeholder with legal entity name and dedicated privacy email." |
| `docs/legal/release-legal-checklist.md:7` | "- [ ] Replace placeholder legal entity/contact language in Privacy Policy and Terms." |

*Nota: coincidencias `"placeholders": { ... }` en ARB son metadatos ICU, no texto legal placeholder.*

### 4.3 Info.plist / localización iOS

- `ios/Runner/Info.plist` tiene `NSPhotoLibraryUsageDescription` en inglés y `CFBundleLocalizations` incluye `en`, `es`.
- `ios/Runner/en.lproj/InfoPlist.strings` y `ios/Runner/es.lproj/InfoPlist.strings` existen y contienen `NSPhotoLibraryUsageDescription` localizado.
- **Conclusión:** soporte ES presente; no se requiere cambio para localización básica de permiso. Revisar consistencia de copy con producto actual si se desea.

### 4.4 Firma de release sin key.properties

- `android/app/build.gradle.kts:31-38` carga `android/key.properties` si existe; `:50-63` crea `signingConfigs.release` solo si existe; `buildTypes.release` usa release config si existe, si no **cae a `signingConfigs.getByName("debug")`**.
- **Implicación:** `flutter build apk --release` / `appbundle --release` **no fallará por falta de firma** en esta configuración; se firmará con debug. Esto facilita dev pero **puede producir artefactos de release firmados con debug por error**. **No verificado** con ejecución real de build release.
- Recomendación: para release real, exigir key.properties/CI secret o hacer fallar el build si falta (cambio intencional, no aplicado).

### 4.5 CI

**`.github/workflows/ci.yml`** (tal cual):
```yaml
name: CI

on:
  push:
  pull_request:

jobs:
  analyze-and-test:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.44.2'
          channel: stable
          cache: true

      - name: Install dependencies
        run: flutter pub get

      - name: Generate localizations
        run: flutter gen-l10n

      - name: Check formatting
        run: dart format --output=none --set-exit-if-changed .

      - name: Analyze
        run: flutter analyze

      - name: Test
        run: flutter test
```

- **Funcionaría tal cual salvo formato:** Flutter 3.44.2 fijado, pasos estándar. Actualmente **fallaría** por `dart format --output=none --set-exit-if-changed .` en `test/media_photo_preview_test.dart` (ver Parte 1). Sin secretos.
- Falta build Android/iOS/release, cache de pub opcional adicional; no requerido por la tarea, pero útil.

### 4.6 README vs comportamiento actual

- **Coincide mayormente:** documenta imágenes y vídeos, paginación por offset, portrait iPhone, persistencia de sesión en dos claves con debounce, firma release Android. Ejecutar incluye `flutter test` sin número fijo.
- **Riesgos/inexactitudes menores:** README sigue muy extenso y contiene secciones "Próximos incrementos"/"Verificación actual" con algunas afirmaciones históricas; no es un contrato formal. La sección "Flutter 3.44.2 / Dart 3.12.2" debe mantenerse sincronizada con CI y entorno real.
- **No verificado:** que toda la lista "Implementado" refleje exactamente el estado tras todos los commits recientes de UI (p. ej. visor full-screen, mute video, empty states).

## Parte 5 — Lo que falta (priorizado antes de publicar)

| Prioridad | Item | Archivo:línea / evidencia | Por qué | Requiere prueba en dispositivo real |
|---|---|---|---|---|
| **Alta** | Corregir formato de `test/media_photo_preview_test.dart` para que pase CI | `test/media_photo_preview_test.dart` (format check falla) | Bloquea CI actual. | No. |
| **Alta** | Reemplazar placeholders legales (contacto/entidad/privacy/DMCA) antes de publicación pública | `app_en.arb:185`, `app_es.arb:185`, `docs/legal/privacy-inventory.md:94`, `docs/legal/release-legal-checklist.md:7`, `docs/legal/dmca-assessment.md:30` | Release/store compliance y confianza legal. | No (legal/proceso). |
| **Alta** | Validar borrado real en Android 9/10/11+ y iOS (permisos, confirmaciones sistema, resultados parciales) | `device_gallery_repository.dart` deleteMedia; `AndroidManifest.xml`; `Info.plist` | photo_manager/delete behavior es nativo; fakes no cubren. | **Sí, Android y iOS.** |
| **Alta** | Decidir política de firma release: evitar firmar release con debug por accidente | `android/app/build.gradle.kts:50-63` | Riesgo de publicar artefacto con debug keystore. | No, pero validar pipeline de release. |
| **Media** | Invalidar/actualizar álbumes tras `manageLimited` aunque access/count no cambien | `gallery_controller.dart:319-333,244-246` | Puede dejar álbumes obsoletos tras cambiar selección limitada. | **Sí, iOS limitado / Android Photo Picker si aplica.** |
| **Media** | Revisar migración v1 cleanup: catch borra keys (`_clearLegacy/_remove` en catch) | `cleanup_controller.dart:820-827` | Puede descartar sesión recuperable ante error inesperado de lectura/escritura. | No, pero probar con almacenamiento corrupto/interrumpido. |
| **Media** | Añadir cobertura automatizada/manual para mute/unmute video | `media_video_preview.dart:173,201-212`, `test/ui_4_4b_test.dart` | Feature implementado sin test automatizado de toggle. | **Sí, Android/iOS** (audio real). |
| **Media** | Actualizar CHANGELOG con cobertura clara de commits recientes de lib o política explícita | `CHANGELOG.md` | Trazabilidad de release. | No. |
| **Media** | Ejecutar `flutter pub outdated` y revisar actualización de `photo_manager`/KGP warning | `pubspec.yaml`, `pubspec.lock`, build warning | Evitar bloqueos futuros de build (KGP/Built-in Kotlin). | No para outdated; sí smoke en dispositivo tras upgrade. |
| **Baja** | Revisar `removeDeleted` descuenta `deleted.length` del total | `gallery_controller.dart:350-360` | Posible deriva menor de contador. | No. |
| **Baja** | Revisar cache `_albumCache` en repo tras refresh normal | `device_gallery_repository.dart:9-15,345-367` | Posible stale cache interna; provider ya se invalida en varios casos. | No. |
| **Baja** | A11y/UX: test de semántica y tap targets ya agregados; seguir auditando con TalkBack/VoiceOver | varios `test/a11y_*`, UI | Cobertura automatizada no sustituye lector de pantalla real. | **Sí, Android TalkBack y iOS VoiceOver.** |

## Resumen ejecutivo

- **Estado general:** 121 tests pasando, `flutter analyze` limpio, `flutter build apk --debug` OK. No hay cambios sin commitear.
- **Bloqueador inmediato:** formato falla en `test/media_photo_preview_test.dart`, por lo que CI actual fallaría.
- **Riesgos principales antes de publicar:** placeholders legales, validación nativa real de borrado/permiso en Android+iOS, y política de firma release (fallback a debug).
- **Hallazgos originales:** varios cerrados con evidencia (B1,B5,B10,B11,B13,B14,U1,U3,U4,U6,U7,U9,P2-P5,S1,Q2,Q3, etc.), pero muchos IDs no pudieron mapearse por falta de definición original en repo/contexto; marcados como NO VERIFICADO.

