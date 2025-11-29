import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController senhaController = TextEditingController();
  bool showLoginFields = false;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(  // Adicionando a rolagem
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 24),

                  // "Fatec" - maior e centralizado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Fatec',
                        style: tt.displayLarge?.copyWith(
                          fontSize: 50, 
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // "Rio Preto"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rio Preto',
                        style: tt.titleLarge?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFB7413D),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),
                  Text(
                    'Seja Bem Vindo',
                    style: tt.titleLarge?.copyWith(
                      fontSize: 28,
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Efetue seu Acesso',
                    style: tt.bodySmall?.copyWith(
                      fontSize: 16,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Card com opções
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Funcionário (Google)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.login),
                              label: vm.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Entrar com Google'),
                              onPressed: vm.isLoading
                                  ? null
                                  : () async {
                                      try {
                                        await context.read<LoginViewModel>().loginFuncionarioComGoogle();
                                        if (!mounted) return;

                                        // Redireciona para a tela certa, dependendo do tipo de usuário
                                        if (vm.user?.tipoUsuario == 'Funcionario') {
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(builder: (_) => const HomeFuncionarioView()),
                                          );
                                        } else if (vm.user?.tipoUsuario == 'SuporteTI') {
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(builder: (_) => const HomeSuporteView()),
                                          );
                                        }
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Falha no login Google: $e')),
                                        );
                                      }
                                    },
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Toggle Suporte TI
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: vm.isLoading
                                  ? null
                                  : () => setState(() => showLoginFields = !showLoginFields),
                              child: Text(
                                showLoginFields
                                    ? 'Ocultar Acesso Suporte T.I.'
                                    : 'Acesso Suporte T.I. (e-mail e senha)',
                              ),
                            ),
                          ),

                          if (showLoginFields) ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: emailController,
                              decoration: const InputDecoration(
                                labelText: 'Gmail',
                                hintText: 'suporte@gmail.com',
                              ),
                              keyboardType: TextInputType.emailAddress,
                              enabled: !vm.isLoading,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: senhaController,
                              decoration: const InputDecoration(
                                labelText: 'Senha',
                                hintText: '********',
                              ),
                              obscureText: true,
                              enabled: !vm.isLoading,
                              onSubmitted: (_) => _loginSuporte(context, vm),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: vm.isLoading ? null : () => _loginSuporte(context, vm),
                                child: vm.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Text('Acessar'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: vm.isLoading ? null : () {/* sua ação de recuperação */},
                              child: const Text('Esqueceu sua senha?  Clique aqui!'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _loginSuporte(BuildContext context, LoginViewModel vm) async {
    final email = emailController.text.trim();
    final senha = senhaController.text;
    if (email.isEmpty || senha.isEmpty) return;

    try {
      await context.read<LoginViewModel>().loginSuporteEmailSenha(email, senha);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeSuporteView()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha no login SuporteTI: $e')),
      );
    }
  }
}
