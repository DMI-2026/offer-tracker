/* Configuración pública de la web.
 *
 * - CAZA_API_URL: API Express opcional. Si la pones, el login pasa por
 *   /api/auth/* (validación y límites también en el backend) y las búsquedas
 *   usan /api/productos. Vacía = Firebase Auth directo + JSON local.
 * - CAZA_FIREBASE: proyecto público de Firebase (la API key es pública;
 *   los permisos reales los ponen Firebase Auth, Firestore y Storage).
 */
window.CAZA_API_URL = '';
// Las fotos del feed son contenido de terceros. Por defecto no se copian;
// se muestra un icono y el enlace a la publicación original. Cámbialo a true
// solo si tienes autorización expresa para usar esas imágenes.
window.CAZA_MOSTRAR_IMAGENES_FEED = false;
window.CAZA_FIREBASE = {
  apiKey: 'AIzaSyD5OiyBVm8SHSooSjlI7Il58CXGd6aF4Z4',
  projectId: 'offer-tracker-10c',
};
