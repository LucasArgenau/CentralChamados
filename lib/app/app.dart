import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:central_chamados_fatec/modules/login/view/login_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_detail_suporte_view.dart'; // Certifique-se de importar a tela de detalhes
import 'package:central_chamados_fatec/core/services/session_service.dart';
import 'package:central_chamados_fatec/app/theme.dart';

class CentralChamadosApp extends StatelessWidget {
  const CentralChamadosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginViewModel()..carregarSessao()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Central de Chamados FATEC',
        theme: AppTheme.light(),
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginView(),
          '/homeSuporte': (context) => const HomeSuporteView(),
          '/homeFuncionario': (context) => const HomeFuncionarioView(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/ticket_detail_suporte_view') {
            final ticketId = settings.arguments as String;  // Obtendo o ticketId passado como argumento
            return MaterialPageRoute(
              builder: (context) => TicketDetailSuporteView(ticketId: ticketId), // Passando o ticketId para a tela de detalhes
            );
          }
          return null; // Roteamento padrão
        },
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [
          Locale('pt', 'BR'),
        ],
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>( // Monitora as mudanças de autenticação
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (authSnap.hasError) {
          return const Scaffold(body: Center(child: Text('Erro de autenticação')));
        }
        final u = authSnap.data;
        if (u == null) return const LoginView();

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>( // Monitora os dados do usuário
          stream: FirebaseFirestore.instance.collection('users').doc(u.uid).snapshots(),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (userSnap.hasError) {
              return const Scaffold(body: Center(child: Text('Erro ao carregar usuário')));
            }

            final data = userSnap.data?.data();
            if (data == null) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final tipo = data['tipoUsuario'] as String?;
            if (tipo == null) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // Salva a sessão do usuário no serviço de sessão
            SessionService.saveUserSession(
              userId: u.uid,
              tipoUsuario: tipo,
              nome: data['nome'] as String? ?? '',
              email: data['email'] as String? ?? '',
            );

            // Navega para a tela apropriada de acordo com o tipo de usuário
            return tipo == 'SuporteTI'
                ? const HomeSuporteView()
                : const HomeFuncionarioView();
          },
        );
      },
    );
  }
}
