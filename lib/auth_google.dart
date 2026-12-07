import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthGoogle {
  AuthGoogle({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  User? _usuarioAtual;
  bool _carregandoLogin = false;

  User? get usuarioAtual => _usuarioAtual ?? _auth.currentUser;
  bool get carregandoLogin => _carregandoLogin;
  Stream<User?> get mudancasUsuario => _auth.authStateChanges();

  Future<User?> entrarComGoogle() async {
    _carregandoLogin = true;
    try {
      final contaGoogle = await _googleSignIn.signIn();
      if (contaGoogle == null) {
        return null;
      }
      final autenticado = await contaGoogle.authentication;
      final credencialFirebase = GoogleAuthProvider.credential(
        idToken: autenticado.idToken,
        accessToken: autenticado.accessToken,
      );
      final resultado = await _auth.signInWithCredential(credencialFirebase);
      _usuarioAtual = resultado.user;
      return _usuarioAtual;
    } finally {
      _carregandoLogin = false;
    }
  }

  Future<void> sairDaConta() async {
    _carregandoLogin = true;
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
      _usuarioAtual = null;
    } finally {
      _carregandoLogin = false;
    }
  }
}
