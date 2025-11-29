import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:central_chamados_fatec/app/app.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/data/models/user_model.dart';
import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';

// Fake AuthService para teste de login Google
class FakeAuthService extends LoginViewModel {
  final UserModel? fakeUser;

  FakeAuthService({this.fakeUser});

  @override
  Future<void> login() async {
    isLoading = true;
    notifyListeners();

    // Simula atraso do login
    await Future.delayed(const Duration(milliseconds: 100));

    // Define o usuário logado
    if (fakeUser != null) {
      user = fakeUser;
    }

    isLoading = false;
    notifyListeners();
  }
}

void main() {
  testWidgets('Redireciona para HomeFuncionarioView após login Google', (WidgetTester tester) async {
    final fakeUser = UserModel(
      userId: '1',
      googleId: '', // Não usado para Google
      nome: 'Funcionario Teste',
      email: 'user@gmail.com',
      tipoUsuario: 'Funcionario',
      criadoEm: DateTime.now(),
      atualizadoEm: DateTime.now(),
    );

    final viewModel = FakeAuthService(fakeUser: fakeUser);

    await tester.pumpWidget(
      ChangeNotifierProvider<LoginViewModel>(
        create: (_) => viewModel,
        child: const CentralChamadosApp(),
      ),
    );

    // Verifica se o botão "Entrar com Google" aparece
    expect(find.text('Entrar com Google'), findsOneWidget);

    // Simula clique no botão de login
    await tester.tap(find.text('Entrar com Google'));
    await tester.pump(); 
    await tester.pump(const Duration(milliseconds: 150)); 

    // Verifica se redirecionou para HomeFuncionarioView
    expect(find.byType(HomeFuncionarioView), findsOneWidget);
  });

  testWidgets('Redireciona para HomeSuporteView após login Google', (WidgetTester tester) async {
    final fakeUser = UserModel(
      userId: '2',
      googleId: '',
      nome: 'Suporte Teste',
      email: 'suporte@gmail.com',
      tipoUsuario: 'SuporteTI',
      criadoEm: DateTime.now(),
      atualizadoEm: DateTime.now(),
    );

    final viewModel = FakeAuthService(fakeUser: fakeUser);

    await tester.pumpWidget(
      ChangeNotifierProvider<LoginViewModel>(
        create: (_) => viewModel,
        child: const CentralChamadosApp(),
      ),
    );

    await tester.pump(); 
    await tester.pump(const Duration(milliseconds: 150)); 

    // Verifica se redirecionou para HomeSuporteView
    expect(find.byType(HomeSuporteView), findsOneWidget);
  });

  testWidgets('Abre HomeFuncionarioView direto quando já existe sessão', (WidgetTester tester) async {
    final fakeUser = UserModel(
      userId: '3',
      googleId: '',
      nome: 'Funcionario Logado',
      email: 'logged@gmail.com',
      tipoUsuario: 'Funcionario',
      criadoEm: DateTime.now(),
      atualizadoEm: DateTime.now(),
    );

    final viewModel = FakeAuthService(fakeUser: fakeUser);

    await tester.pumpWidget(
      ChangeNotifierProvider<LoginViewModel>(
        create: (_) => viewModel,
        child: const CentralChamadosApp(),
      ),
    );

    await tester.pump(); 
    await tester.pump(const Duration(milliseconds: 150)); 

    // Verifica que HomeFuncionarioView é exibida direto
    expect(find.byType(HomeFuncionarioView), findsOneWidget);
    expect(find.text('Entrar com Google'), findsNothing);
  });
}
