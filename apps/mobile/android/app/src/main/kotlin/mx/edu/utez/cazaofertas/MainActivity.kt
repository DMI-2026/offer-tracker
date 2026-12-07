package mx.edu.utez.cazaofertas

import io.flutter.embedding.android.FlutterFragmentActivity

// O1: local_auth muestra el diálogo biométrico con androidx.biometric, que
// exige una FragmentActivity; con FlutterActivity la autenticación siempre falla.
class MainActivity : FlutterFragmentActivity()
