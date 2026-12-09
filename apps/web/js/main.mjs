/* Punto de entrada único de la web (ES modules, sin bundler).
 *
 * Los módulos existentes siguen siendo UMD/globales para poder probarse con
 * `node --test`, pero aquí se cargan en un orden explícito como módulos ES.
 * Así el orden de dependencias deja de depender de etiquetas <script>.
 */
import './dominio/validacion.js';
import './dominio/tiendas.js';
import './config.js';
import './iconos.js';
import './datos.js';
import './util.js';
import './ofertas.js';
import './estado.js';
import './filtros.js';
import './cuentas.js';
import './componentes.js';
import './producto.js';
import './navegacion.js';
import './auth.js';
import './notificaciones.js';
import './capacidades.js';
import './nube.js';
import './api.js';
import './app/contexto.js';
import './app/inicio.js';
import './app/listas.js';
import './app/ficha.js';
import './app/acceso.js';
import './app/reporte.js';
import './app/ajustes.js';
import './app.js';
import './pwa.js';
