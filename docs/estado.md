# Estado del proyecto y requisitos (docs/estado.md)

> Documento de control para H4–H7. Última revisión: 2026-12-07.
> Fuente: `proyecto-integrador_enunciado.pdf`, secciones 2 a 8.
> Leyenda: ✅ cumple · 🟡 parcial /requiere evidencia · ❌ falta.

## 1. Documentos

| Documento | Ruta | Estado |
| --- | --- | --- |
| Alcance y decisiones (SOW) | `docs/01-alcance.md` | ✅ |
| Requisitos e historias | `docs/02-prd.md` | ✅ |
| Integraciones | `docs/03-integraciones.md` | ✅ |
| Arquitectura | `docs/04-arquitectura.md` | ✅ |
| Modelo de datos | `docs/05-datos.md` | ✅ |
| Convenciones | `docs/06-convenciones.md` | ✅ |
| Planeación y estrategia de versionamiento | `docs/planeacion/README.md` | ✅ |
| Estado y brechas | `docs/estado.md` | ✅ |
| Permisos, inventario y evidencia | `docs/permisos.md` | 🟡 código listo, capturas en dispositivo pendientes |
| Reporte de pruebas | `docs/pruebas.md` | ✅ |
| Reporte de QA | `docs/reporte-qa.md` (corrida de la v1); recorrido vigente de la web en `apps/web/docs/smoke.md` (`docs/qa.md` es la lista histórica) | ✅ |
| Distribución | `docs/distribucion/README.md` | 🟡 procedimiento listo, builds pendientes |
| Bitácora de IA | `docs/ia/bitacora.md` | ✅ |

## 2. Requisitos funcionales

| ID | Estado | Qué hay / qué falta |
| --- | --- | --- |
| F1 | ✅ | Registro, inicio, cierre, persistencia y **recuperación de contraseña** con Firebase Auth; Express verifica el token (S4). |
| F2 | ✅ | Entidades con CRUD en la nube: `ofertas/{id}`, `reportes/{id}` y `favoritos/{id}` (pertenecientes al usuario). Reglas con dueño y primitivas de alta/consulta/edición/baja probadas. En el diseño de la web, «Mis reportes» (Cuenta → Ajustes) lista, edita (precio, tienda, descripción y foto) y borra los reportes de Firestore, con «Ver foto» si hay `con_foto`. |
| F3 | ✅ | Servicio de proveedor de precios en Express con URL y credencial por entorno, timeout de 5 s, validación de respuesta y respaldo al catálogo de ejemplo con aviso solo fuera de producción (en producción, sin `ofertas.json` válido responde 503 `SIN_DATOS`). `apps/api/.env.example` documenta las variables sin secretos. |
| F4 | ✅ | Login, Inicio, Buscar, Favoritos, Alertas, Cuenta, Ajustes, Reportes y lector QR, con navegación inferior y `Navigator.push`. |
| F5 | ✅ | Validación en cliente (formularios, controladores) y reglas equivalentes en Firestore (C-18). La API usa la misma validación compartida (`apps/web/js/dominio/validacion.js`, C-12): recorta la búsqueda a 80 caracteres y valida alertas, registro e inicio de sesión, con 400 `VALIDACION` sin detalles internos. |
| F6 | ✅ | Todas las pantallas remotas (`Buscar`, `Favoritos`, `Alertas`, `Cuenta y nube` y `Reportes`) muestran explícitamente carga, datos, vacío y error con opción de reintento. |
| F7 | ✅ | `connectivity_plus` detecta la pérdida de red; el repositorio con caché conserva el último resultado, muestra aviso «Sin conexión» y permite reintentar sin cerrar la app. |

## 3. Seguridad

| ID | Estado | Detalle |
| --- | --- | --- |
| S1 | 🟡 | `flutter_secure_storage` guarda el uid de sesión; el token lo administra el SDK nativo de Firebase. Falta verificar el borrado en dispositivo limpio. |
| S2 | 🟡 | Release exige HTTPS; debug permite `http://localhost` con manifiesto de red solo en debug. Falta probar release. |
| S3 | ✅ | Sin secretos en el repositorio (`google-services.json` y `firebase_options.dart` son configuración pública). `apps/api/.env.example` documenta las variables sin valores reales; keystore y credenciales quedan fuera. |
| S4 | ✅ | Reglas de Firestore por identidad, con `editores/{uid}` y dueño de reporte; Express verifica `verifyIdToken` y filtra alertas por `req.usuario.uid`, con pruebas de 401 y aislamiento entre usuarios. |
| S5 | 🟡 | Los mensajes al usuario son legibles y no muestran códigos técnicos; falta revisar logs de release. |
| S6 | 🟡 | Inventario completo en `docs/permisos.md` y aviso de privacidad en Ajustes. Falta evidencia física de los tres estados. |
| S7 | ✅ | Validación de entradas en cliente y de respuestas (`Oferta.desdeJson`), reglas en la nube con límites (C-18) y la API con la validación compartida (C-12). |
| S8 | 🟡 | Auditoría documentada en `docs/dependencias.md`: publishers verificados en pub.dev, sin descontinuadas, `npm audit` en 0 en la API (en `rules-tests`, 14 moderadas de `firebase-tools`, solo herramienta de desarrollo, C-20); dos overrides justificados por compatibilidad con rutas de Windows con espacios. Actualización de majors queda como mejora pendiente. |

### Pendientes de seguridad con plan (H7)

| Tema | Estado | Plan mínimo |
| --- | --- | --- |
| Tope de documentos por usuario (#39) | ✅ | Implementado con ranuras: la app crea en `{uid}_0` a `{uid}_99` (mismo patrón que las alertas) y la regla `ranuraDeReporte` rechaza cualquier otro id. El controlador elige la primera libre y avisa al llegar a 100. |
| Alerta de presupuesto en GCP (#39) | ❌ | Consola de GCP → Facturación → Presupuestos → alerta al 50 % y 90 % con aviso por correo. No se puede versionar; se documenta aquí y en `docs/permisos.md`. |
| Evidencia de los tres estados en dispositivo físico | ❌ | Probar P1, P2 y P3 en un Android físico y pegar capturas en `docs/permisos.md` §3. |
| Protección de ramas en GitHub (#50) | ❌ | Pasos en `docs/ci.md` §2 (Settings → Rules). |

## 4. Capacidades del dispositivo

| ID | Estado | Detalle |
| --- | --- | --- |
| P1 Cámara/galería | 🟡 | `image_picker` con reducción a 1024 px de ancho / calidad 60; la foto se valida (JPEG real, máx. 300 000 bytes), se sube a Firestore (`fotos/{reporteId}`, base64, solo su dueño; D-17, sin Storage) y se guarda una copia local como caché; se borra con el reporte. Las reglas de `fotos` y `con_foto` están probadas en el emulador (13 pruebas nuevas). Diálogo en contexto y alternativa de galería. El diseño de la web (`CazaApp`) usa los mismos servicios: sube la foto tras crear el reporte (`con_foto`) y la conserva si falla. Falta evidencia en teléfono real y volver a publicar las reglas (`docs/tareas-consola.md`, tarea 1). |
| P2 Ubicación | 🟡 | `geolocator` con precisión media, permiso en contexto (la explicación solo si no está concedido), detección de GPS apagado y zona manual; con ubicación la zona dice «Cercana a mi ubicación». Solo se usa en Reportes (la cercanía se quitó, D-16). Sin `ACCESS_FINE_LOCATION`. Falta evidencia en teléfono real. |
<<<<<<< HEAD
| P3 Notificaciones | 🟡 | Recordatorio diario y de prueba, permiso en contexto, tres estados e interruptor (también en el diseño de la web: «Recordatorio diario» en Cuenta → Ajustes); avisos push de alertas por FCM. El manifest declara los receptores de `flutter_local_notifications` y `RECEIVE_BOOT_COMPLETED` (sin ellos el recordatorio nunca llegaba, #108). Falta evidencia física. |
| O1 Biometría (2) | 🟡 | `local_auth` (con `FlutterFragmentActivity`) para confirmar guardar, editar o borrar un reporte; solo cuenta como disponible con una huella o rostro registrado. Sin biometría, diálogo de confirmación. Falta evidencia física. |
=======
| P3 Notificaciones | 🟡 | Recordatorio diario y de prueba, permiso en contexto, tres estados e interruptor; avisos push de alertas por FCM. El manifest declara los receptores de `flutter_local_notifications` y `RECEIVE_BOOT_COMPLETED` (sin ellos el recordatorio nunca llegaba, #108). Falta evidencia física. |
| O1 Biometría (2) | 🟡 | `local_auth` (con `FlutterFragmentActivity`) para confirmar guardar, editar o borrar un reporte; solo cuenta como disponible con una huella o rostro registrado. Sin biometría, diálogo de confirmación. También en el diseño de la web (publicar, editar y borrar en «Mis reportes»). Falta evidencia física. |
>>>>>>> origin/feat/123a-reportes-nube
| O2 Escáner QR (2) | 🟡 | `mobile_scanner` en vivo; antes de abrirlo se explica y pide la cámara, si falla se explica en español con «Abrir ajustes», y el código se anota en la descripción del reporte. Falta evidencia física. |
| O7 Contacto (1) | 🟡 | `url_launcher` con `wa.me`, sin permisos de contactos; a un número de 10 dígitos se le antepone la lada 52; también en la ficha de oferta del diseño de la web. Falta evidencia. |
| O10 Compartir (1) | 🟡 | `share_plus` con la hoja del sistema, también en la ficha de oferta del diseño de la web (texto sin datos personales). Falta evidencia. |

**Optativas: 6 de 6 puntos**, cuatro capacidades distintas, ninguna de 3 puntos.

Cada capacidad vive detrás de una interfaz en `apps/mobile/lib/capacidades/` y
se inyecta desde `ServiciosCapacidades`, por lo que puede sustituirse por un doble
en pruebas. La lógica de negocio está en `ReportesController` (vista →
controlador → repositorio → servicio).

## 5. Pruebas y calidad

| Requisito | Estado | Detalle |
| --- | --- | --- |
| 8 unitarias | ✅ | 333 pruebas Flutter en total al 2026-12-09 (incluye controladores, favoritos, QR, contacto, permisos, reportes, sesión, caché, ficha, onboarding, alertas, avisos push, voz y tema). Totales de todas las suites en `docs/pruebas.md`. |
| 4 de widget | ✅ | Búsqueda, Favoritos (4 estados y confirmación), Inicio, Ajustes (permiso denegado y estados), nivelación y Reportes. |
| 1 de integración | ✅ | `test/integracion/flujo_principal_test.dart`: sesión → nube → foto/ubicación → listado. |
| Un solo comando | ✅ | `./scripts/check.sh` (format, analyze, Flutter, API, feed y web). |
| Reglas en emulador | ✅ | 47 pruebas de Firestore (ver `docs/pruebas.md`) en `apps/mobile/rules-tests/` (incluye `fotos` y `con_foto`, D-17; no hay reglas de Storage); corren en CI (job `reglas`) y en local con `npm run test:emulador`. |
| Debug y release | ✅ | APK arm64 y AAB release `2.1.0+3` compilados y firmados con la llave estable; hashes y Release `v2.1.0` en `docs/distribucion/README.md`. |

## 6. Liberación y repositorio

| Requisito | Estado |
| --- | --- |
| AAB/APK release firmados, SemVer + build | ✅ Versión `2.1.0+3`; artefactos firmados y hashes registrados (`docs/distribucion/README.md`) |
| Keystore y contraseñas fuera del repositorio | ✅ (`.gitignore` los excluye) |
| Instalación limpia / App Distribution | ❌ procedimiento documentado,sin ejecutar |
| README con caso, integrantes y ejecución | ✅ |
| Tabla de responsables por capacidad | ✅ en `docs/planeacion/README.md` y `docs/permisos.md` |
| PR con al menos 1 aprobación | 🟡 #26 aprobado; #22 y #24 se integraron por decisión del propietario sin aprobación ajena |
| Evidencia individual por commits | ✅ (varios integrantes en el historial) |

## 7. Funcionalidades extras (fuera del mínimo)

| Extra | Estado | Detalle |
| --- | --- | --- |
| Modo oscuro | ✅ | `PreferenciasTema` + `crearTemaApp(brightness)` + interruptor en Cuenta. |
| Onboarding de 3 pantallas | ✅ | `lib/onboarding/`, se muestra solo la primera vez. |
| Búsquedas guardadas / alertas editables | ✅ | Entidad `alertas/{id}` con CRUD por uid y reglas; `AlertasPage` con alta, edición, pausa y baja. |
| Voz → búsqueda | ✅ | `speech_to_text` detrás de `ServicioVoz`, en `es-MX`, con la consulta `RecognitionService` en el manifest; botón de micrófono en Buscar (y en la barra del diseño de la web, con explicación previa del permiso) con estados «Escuchando…» y «no disponible en este teléfono». |
| Orden por cercanía | ❌ Quitado | Usaba coordenadas inventadas; se quitó (D-16). |
| Push real por bajada (FCM) | 🟡 | Implementado: la API evalúa las alertas cada 30 min y avisa por FCM (A-03, D-15); la app registra el token en `dispositivos/{uid}`. Falta desplegar la imagen nueva, publicar las reglas y la evidencia en teléfono real. |

## 8. Lo que todavía bloquea la entrega final

1. **Evidencia en dispositivo físico** de P1, P2, P3, O1 y O2 (tres estados).
2. **Instalación limpia** y expediente de tienda (H7): procedimiento listo en `docs/distribucion/README.md`.
3. **S8**: actualizar majors de dependencias cuando se ejecute fuera de Windows con rutas con espacios (auditoría ya documentada).
4. **Aprobación ajena** de los PR integrados, si el docente la exige como evidencia.

Fechas: H5 fue 27 nov, H6 es 4 dic y la defensa H7 del 7 al 11 de diciembre.
