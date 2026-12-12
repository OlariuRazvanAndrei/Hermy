import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/mascot_state.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/habitat_scaffold.dart';
import '../widgets/mascot_view.dart';

/// Email + password login (Supabase). After a successful login the app
/// switches screens by itself (it listens to [AuthService.sessionVersion]).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _newAccount = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The mascot watches the fields, so it must rebuild when focus moves.
    _emailFocus.addListener(_refresh);
    _passwordFocus.addListener(_refresh);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  MascotExpression get _expression {
    if (_busy) return MascotExpression.thinking;
    if (_passwordFocus.hasFocus) return MascotExpression.shy;
    if (_emailFocus.hasFocus) return MascotExpression.listening;
    return MascotExpression.normal;
  }

  String get _title => _newAccount ? 'Salut! Eu sunt $kMascotName.' : 'Bine ai revenit!';

  String get _subtitle {
    if (_passwordFocus.hasFocus) return 'Nu mă uit, promit.';
    return _newAccount
        ? 'Fă-ți un cont ca să-ți păstrez progresul.'
        : 'Intră în cont și continuăm de unde am rămas.';
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = AuthService.instance;
      if (_newAccount) {
        await auth.signUp(email: _email.text, password: _password.text);
      } else {
        await auth.signIn(email: _email.text, password: _password.text);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      body: HabitatScaffold(
        // A failed login clouds the sky over: the mascot feels it too.
        state: error == null ? MascotState.happy : MascotState.sad,
        expression: _expression,
        skyFraction: 0.34,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              HermesSpace.l, HermesSpace.xl, HermesSpace.l, HermesSpace.l),
          child: SafeArea(
            top: false,
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_title, style: headline()),
                    const SizedBox(height: HermesSpace.s),
                    Text(_subtitle, style: mascotVoice(size: 17)),
                    const SizedBox(height: HermesSpace.l),
                    TextFormField(
                      controller: _email,
                      focusNode: _emailFocus,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (value) => (value ?? '').contains('@')
                          ? null
                          : 'Scrie o adresă de email.',
                      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                    TextFormField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Parolă',
                        helperText: 'Cel puțin 6 caractere',
                      ),
                      validator: (value) => (value ?? '').length >= 6
                          ? null
                          : 'Parola trebuie să aibă cel puțin 6 caractere.',
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: HermesSpace.l),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(_newAccount ? 'Creează contul' : 'Intră în cont'),
                    ),
                    const SizedBox(height: HermesSpace.s),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _newAccount = !_newAccount;
                                _error = null;
                              }),
                      child: Text(_newAccount
                          ? 'Am deja cont'
                          : 'Nu am cont, vreau unul nou'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
