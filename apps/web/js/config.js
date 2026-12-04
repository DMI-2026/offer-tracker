/* Configuración pública de la web.
 *
 * - CAZA_API_URL: API Express opcional (por defecto vacía: la web funciona
 *   con las ofertas reales del JSON y Firebase Auth).
 * - CAZA_FIREBASE: proyecto público de Firebase (la API key es pública;
 *   los permisos reales los ponen Firebase Auth, Firestore y Storage).
 */
window.CAZA_API_URL = '';
window.CAZA_FIREBASE = {
  apiKey: 'AIzaSyD5OiyBVm8SHSooSjlI7Il58CXGd6aF4Z4',
  projectId: 'offer-tracker-10c',
};
