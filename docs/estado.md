# Estado del proyecto y requisitos (docs/estado.md)

> Documento de control para los hitos H4–H7. Última revisión: 2026-11-12,
> rama `feat/2-lalo-busqueda-ofertas`, commit `034cb`.
> Fuente principal: `proyecto-integrador_enunciado.pdf` (secciones 2 a 8).

## 1. Dónde está cada documento

| Documento | Ruta | Estado |
| --- | --- | --- |
| Alcance y decisiones (SOW) | `docs/01-alcance.md` | Existe |
| Requisitos de producto e historias H-01 a H-04 | `docs/02-prd.md` | Existe |
| Integraciones (precios, Auth, FCM) | `docs/03-integraciones.md` | Existe |
| Arquitectura por capas | `docs/04-arquitectura.md` | Existe |
| Modelo de datos (6 entidades) | `docs/05-datos.md` | Existe |
| Convenciones, ramas y pruebas | `docs/06-convenciones.md` | Existe |
| **Estado y brechas (este documento)** | `docs/estado.md` | Existe |
| Planeación del curso | `docs/planeacion/` | **Falta** |
| Inventario de permisos y evidencia | `docs/permisos.md` | Existe (P3; P1 y P2 planeados) |
| Reporte de pruebas | `docs/pruebas.md` | Existe |
| Distribución (AAB/APK, fichas) | `docs/distribucion/` | **Falta** |
| Bitácora de IA (nivel 4) | `docs/ia/bitacora.md` | **Falta** |

Los documentos 01–06 describen **qué se quiere construir**. Este documento
describe **qué está construido y qué falta para aprobar cada hito**.

## 2. Resumen ejecutivo

- La búsqueda de ofertas funciona de punta a punta con datos simulados:
  Flutter → Express → lista ordenada por precio, con estados de carga, vacío,
  error y reintento.
- Firebase Auth y Firestore ya están integrados (issue #25): registro, inicio,
  cierre y sesión persistente, perfil en `usuarios/{uid}`, ofertas en
  `ofertas/{id}` y reglas de mínimo privilegio publicadas y probadas. Falta
  recuperación de contraseña y que Express valide el token.
- P3 ya tiene notificaciones locales; faltan P1 y P2.
- El backend no valida identidad: confía en el `usuarioId` que manda el cliente
  y `GET /api/alertas` devuelve las alertas de todos.
- El hito H4 era el **12 de noviembre** (hoy). Con el estado actual no se
  cumple F1, F2, S1, S4, S6, P1, P2 ni las optativas. Conviene confirmar
  en Classroom si la fecha se recorrió antes de planear contra ella.
- El enunciado fija la defensa del **7 al 11 de diciembre**; `docs/01-alcance.md`
  dice 15 de diciembre. Tomar como válida la fecha del enunciado hasta que el
  docente confirme.

## 3. Requisitos funcionales (F1–F7)

Leyenda: ✅ cumple · 🟡 parcial · ❌ falta.

| ID | Requisito | Estado | Qué hay / qué falta |
| --- | --- | --- | --- |
| F1 | Registro, inicio, cierre, restauración y recuperación de contraseña | 🟡 | Registro, inicio, cierre y restauración con Firebase Auth ya funcionan y están probados. Faltan recuperación de contraseña y verificación de token en Express. |
| F2 | 2 entidades con alta, consulta, edición y baja en la nube; una del usuario | ❌ | Alertas solo en memoria (`alertasServicio.js`); no hay favoritos ni PostgreSQL. Falta edición y baja. |
| F3 | API de terceros detrás de repositorio, con timeout, errores y credencial fuera del repo | 🟡 | El cliente Flutter tiene timeout de 8 s y valida la respuesta; el backend devuelve un catálogo fijo. Falta proveedor real, variable de entorno y prueba con datos inválidos del proveedor. |
| F4 | 6 pantallas con navegación, incluida perfil/ajustes con privacidad y permisos | 🟡 | Hay 2 de 6: búsqueda y ajustes. Faltan ficha/historial, alertas, favoritos, inicio de sesión y la navegación completa. |
| F5 | Formularios validados en cliente y reglas equivalentes en servidor | 🟡 | El servidor valida monto entero positivo; el cliente solo recorta la consulta. Faltan validaciones de correo, monto y longitud. |
| F6 | Cada pantalla remota con cargando, datos, error y vacío | 🟡 | La búsqueda ya cubre los cuatro estados. Las demás pantallas no existen. |
| F7 | Sin conexión: detectar, indicar y reintentar sin cerrarse | 🟡 | Hay reintento manual y mensaje de error; falta detección real de conectividad (`connectivity_plus`) y caché de la última búsqueda. |

## 4. Seguridad mínima (S1–S8)

| ID | Requisito | Estado | Qué hay / qué falta |
| --- | --- | --- | --- |
| S1 | Token solo en Keychain/Keystore | 🟡 | Firebase Auth guarda la sesión en el almacenamiento seguro de la plataforma; falta documentar y probar el borrado en un dispositivo limpio. |
| S2 | Todo el tráfico por HTTPS | 🟡 | Release exige HTTPS; debug permite `localhost` por `adb reverse`, con manifiesto de red solo en debug. Falta documentar la excepción y probar release. |
| S3 | Cero secretos en el repositorio | 🟡 | Hoy no hay secretos; falta `.env.example`, configuración por ambiente y revisión del historial. |
| S4 | Reglas de nube por identidad, privilegio mínimo y probadas | 🟡 | Firestore ya tiene reglas por identidad: lee quien tiene sesión, escribe solo `editores/{uid}`, nadie borra. Están publicadas y probadas con emulador y dispositivo. La API sigue aceptando cualquier `usuarioId`. |
| S5 | Logs sin datos personales; release sin mensajes técnicos | 🟡 | No se registran datos, pero tampoco hay configuración de release ni revisión de logs. |
| S6 | Inventario de datos, finalidad, retención y aviso de privacidad en la app | 🟡 | Hay aviso de privacidad en Ajustes y `docs/permisos.md` con P3, P1 y P2. Falta completar retención por dato y la evidencia de permisos. |
| S7 | Validar entradas del usuario y respuestas de la API | 🟡 | `Oferta.desdeJson` valida campos; el backend no valida tipos ni límites del cuerpo. |
| S8 | Dependencias vigentes y de publisher verificado | ❌ | Solo `http` y `express`; falta registro de versiones, auditoría y justificación. |

## 5. Capacidades del dispositivo

### Base obligatoria

| ID | Capacidad | Estado | Qué falta |
| --- | --- | --- | --- |
| P1 | Cámara o galería, foto reducida y guardada en nube con acceso del dueño | ❌ | Falta `image_picker`, pantalla de captura y almacenamiento restringido. |
| P2 | Ubicación en primer plano, con alternativa manual y servicio apagado detectado | ❌ | Falta `geolocator`, permiso en contexto y pantalla de zona manual. Historia natural: tiendas cercanas. |
| P3 | Notificación útil, permiso en contexto e interruptor en Ajustes | 🟡 | Recordatorio local diario a las 9:00 y prueba a los 5 s, permiso en contexto, tres estados e interruptor. Falta evidencia en teléfono físico y el push por evento (FCM). |

P3 ya cumple mínimo privilegio, solicitud en contexto, tres estados,
degradación funcional, textos en español e interruptor; falta la evidencia en
teléfono físico. P1 y P2 siguen pendientes de implementar y probar.

### Optativas

El equipo tiene 6 integrantes: el mínimo es **6 puntos**, con al menos 2
capacidades distintas (solo una de 3 puntos cuenta).

| Opción propuesta | Puntos | Uso en Cazaofertas |
| --- | --- | --- |
| O2 Escáner QR/código de barras | 2 | Buscar un producto escaneando su código en una tienda. |
| O1 Biometría | 2 | Desbloquear la sesión o confirmar el borrado de una alerta. |
| O10 Compartir | 1 | Compartir la comparación de precios con la hoja del sistema. |
| O7 Contacto (WhatsApp) | 1 | Enviar una oferta a un contacto con `wa.me`. |

Total: 6 puntos. Requiere aprobación del docente antes de la semana 7 para
las optativas; confirmar si aún se pueden registrar.

## 6. Pruebas y calidad

| Requisito | Estado | Detalle |
| --- | --- | --- |
| 8 pruebas unitarias | ✅ | Backend: 15. Flutter: 29, incluidas las de Auth, Firestore y reglas (`docs/pruebas.md`). |
| 4 pruebas de widget | ✅ | Hay 9: 4 de búsqueda, 5 de Ajustes y las de sesión, incluida la de permiso denegado. |
| 1 prueba de integración del flujo principal | ❌ | Falta el flujo teléfono → Express → base de datos. |
| Un solo comando | ✅ | `./scripts/check.sh` ejecuta analyze, test y pruebas del backend. |
| Arquitectura por capas | 🟡 | Vista → repositorio existe; faltan view model y servicio por capacidad. |
| Versiones debug y release | ❌ | No hay build release ni firma. |

## 7. Liberación y repositorio

| Requisito | Estado |
| --- | --- |
| AAB y APK release firmados, SemVer + build | ❌ |
| Keystore y contraseñas fuera del repositorio | ✅ (no existen todavía) |
| Instalación en dispositivo limpio / App Distribution | ❌ |
| README con caso, integrantes y ejecución | ✅ |
| Tabla de responsables por capacidad | 🟡 (hay roles, no capacidades) |
| PR con al menos 1 aprobación | 🟡 (PR #3 abierto, sin aprobación) |
| Evidencia individual por commits | ❌ (solo hay commits de una persona en esta rama) |

## 8. Orden recomendado de trabajo

1. **Cerrar la base de datos y la identidad (F1, F2, S1, S4).** Firebase Auth
   en Flutter, verificación del token en Express, PostgreSQL para alertas y
   favoritos con filtro por dueño. Sin esto, las alertas y los favoritos no
   pueden considerarse entregables.
2. **Completar las 6 pantallas y sus estados (F4, F5, F6, F7).** Búsqueda,
   ficha con historial, alertas, favoritos, perfil/ajustes y sesión.
3. **Proveedor real de precios (F3, S3, S7).** Adaptador con timeout,
   validación, caché de 6 h y llave en variable de entorno.
4. **Capacidades obligatorias (P1, P2, P3)** con permisos en contexto y
   prueba en teléfono físico.
5. **Optativas (6 puntos)** y documento `docs/permisos.md`.
6. **Pruebas, builds y distribución (H5–H7).**

## 9. Evidencia que debe existir al final

- `docs/planeacion/` con estrategia de versionamiento.
- `docs/permisos.md` con una fila por permiso y capturas de los tres estados.
- `docs/pruebas.md` con unitarias, widget, integración y pruebas en dispositivo.
- `docs/distribucion/` con AAB/APK, hash, versión y expediente de tienda.
- `docs/ia/bitacora.md` con prompts y declaración por entrega.
- Video o demostración en vivo del flujo completo y del modo avión.

## 10. Historias de usuario y prioridad

Prioridades:

- **P0 — bloquea H4.** Sin esto no se puede entregar la Unidad II.
- **P1 — completa la app demostrable.** Pantallas, estados y sesión usable.
- **P2 — capacidades obligatorias.** P1, P2 y P3 del enunciado.
- **P3 — optativas y liberación.** Puntos extra, builds y distribución.

| ID | Historia de usuario | Requisitos | Prioridad | Estado | Criterio de aceptación |
| --- | --- | --- | --- | --- | --- |
| US-01 | Como comprador quiero buscar un producto y ver sus ofertas ordenadas por precio. | F3, F4, F6, F7 | P1 | 🟡 | «audífonos» muestra 3 tiendas de menor a mayor precio en menos de 2 s, con carga, vacío, error y reintento. |
| US-02 | Como comprador quiero ver la ficha con el historial para decidir si compro hoy. | F3, F4, F6 | P2 | ❌ | La ficha muestra 30 días de precios o «sin datos suficientes». |
| US-03 | Como visitante quiero registrarme, iniciar sesión, recuperar mi contraseña y que mi sesión siga abierta al volver. | F1, S1, S2 | **P0** | 🟡 | Registro, login, logout y restauración ya funcionan y están probados; falta la recuperación de contraseña. |
| US-04 | Como usuario quiero crear una alerta de bajada de precio para no revisar la app a diario. | H-03, F2, F5, S4 | **P0** | ❌ | La alerta se guarda en la nube y solo la ve su dueño; monto y producto se validan en cliente y servidor. |
| US-05 | Como usuario quiero consultar, editar y borrar mis alertas. | F2, F4, S4 | **P0** | ❌ | La lista muestra solo mis alertas y cada operación responde en menos de 1 s. |
| US-06 | Como usuario quiero guardar favoritos y verlos desde otro teléfono. | H-04, F2, S4 | P1 | ❌ | Quitar un favorito pide confirmación y la lista se recupera al iniciar sesión en otro dispositivo. |
| US-07 | Como usuario quiero un perfil con privacidad, permisos y cierre de sesión. | F4, S6, P3 | P1 | 🟡 | Ajustes ya muestra aviso de privacidad, interruptor de notificaciones y estado del permiso. Faltan perfil, cierre de sesión y el resto de permisos. |
| US-08 | Como usuario sin conexión quiero ver el último resultado y reintentar sin que la app se cierre. | F7 | P1 | 🟡 | Modo avión: la app avisa, conserva la consulta y recupera los datos al volver. |
| US-09 | Como usuario quiero fotografiar un producto para adjuntarlo a mi registro. | P1 | P2 | ❌ | La foto se reduce antes de subir y solo la ve su dueño; los tres estados del permiso están probados. |
| US-10 | Como usuario quiero ver tiendas cercanas o elegir mi zona manualmente. | P2 | P2 | ❌ | La ubicación se pide al tocar «Usar mi ubicación»; si se niega, se elige una zona de una lista. |
| US-11 | Como usuario quiero recibir un aviso cuando el precio baje de mi monto. | H-03, P3 | P2 | 🟡 | Ya hay recordatorio local diario e interruptor. Falta el push por evento cuando el precio baje y la prueba en dispositivo. |
| US-12 | Como comprador quiero escanear el código de barras de un producto para buscarlo. | O2 | P3 | ❌ | El escaneo abre la búsqueda con el producto correcto. |
| US-13 | Como comprador quiero compartir una comparación por WhatsApp o la hoja del sistema. | O7, O10 | P3 | ❌ | Se comparte un texto o imagen con tienda, precio y fecha. |
| US-14 | Como usuario quiero desbloquear la sesión con biometría. | O1 | P3 | ❌ | Si el dispositivo no tiene biometría, se ofrece el método alternativo. |

Resumen: **3 historias P0**, **5 P1**, **3 P2** y **3 P3**. Las P0 son las que
impiden que F1, F2 y S4 estén en verde.
