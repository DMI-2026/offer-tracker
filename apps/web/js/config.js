/* Configuración pública de la web.
 *
 * - CAZA_API_URL: API Express (D-11, servidor de Oracle). Con ella el login pasa por
 *   /api/auth/* (validación y límites también en el backend) y las búsquedas
 *   usan /api/productos. Vacía = Firebase Auth directo + JSON local.
 * - CAZA_FIREBASE: proyecto público de Firebase (la API key es pública;
 *   los permisos reales los ponen Firebase Auth, Firestore y Storage).
 */
window.CAZA_API_URL = 'https://cazaofertas.duckdns.org';
// Miniaturas del feed: se piden al CDN de la fuente a través de un proxy de
// imágenes (no se alojan en este repositorio). La app muestra atribución y
// enlace a la publicación original. Para producción revisa los términos.
window.CAZA_MOSTRAR_IMAGENES_FEED = true;
window.CAZA_FIREBASE = {
  apiKey: 'AIzaSyD5OiyBVm8SHSooSjlI7Il58CXGd6aF4Z4',
  projectId: 'offer-tracker-10c',
};
