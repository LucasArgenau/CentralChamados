# 🚀 Central de Chamados FATEC

Sistema completo de **gestão de chamados técnicos de TI**, desenvolvido em **Flutter + Firebase**, com arquitetura organizada e foco em resolver um problema real de ambiente acadêmico.

---

## 📌 Sobre o projeto

O **Central de Chamados FATEC** foi desenvolvido para solucionar um problema comum em instituições:  
a falta de organização no processo de abertura, acompanhamento e gerenciamento de chamados técnicos.

Antes da solução:
- Chamados eram informais ou descentralizados
- Dificuldade em identificar equipamentos com problema
- Falta de histórico e rastreabilidade
- Comunicação ineficiente entre usuários e suporte

Com o sistema:
- Todo chamado é **centralizado e estruturado**
- Equipamentos são identificados via **QR Code**
- Existe **rastreabilidade completa**
- O fluxo entre usuário e suporte é organizado

---

## 🎯 Objetivos do sistema

- Centralizar e padronizar chamados técnicos  
- Melhorar o tempo de resposta do suporte  
- Reduzir falhas de comunicação  
- Facilitar a identificação de máquinas  
- Criar histórico estruturado de atendimentos  
- Preparar base para métricas e análise futura  

---

## 🧠 Funcionalidades principais

### 👤 Autenticação e controle de usuários
- Login com **Google Sign-In**
- Integração com **Firebase Authentication**
- Criação automática de usuário no Firestore
- Controle por tipo de usuário:
  - `Funcionario`
  - `SuporteTI`
- Persistência de sessão com **SharedPreferences**

---

### 🧾 Gestão de chamados
- Abertura de chamados com:
  - descrição do problema
  - identificação da máquina
- Armazenamento em **Cloud Firestore**
- Organização por status (estrutura preparada)
- Base para histórico de chamados (timeline futura)

---

### 📷 Identificação inteligente via QR Code
- Leitura de QR Code com câmera (**mobile_scanner**)
- Padrão de identificação: Room_<roomId><linha><coluna>
- Associação automática da máquina ao chamado
- Redução de erro humano no registro

---

### 🔔 Notificações (FCM)
- Registro de token do dispositivo
- Integração com **Firebase Cloud Messaging**
- Estrutura pronta para:
- alertas de atualização de chamado
- notificações para equipe de suporte

---

### 📄 Geração de documentos
- Geração de **PDFs** (relatórios, etiquetas, etc.)
- Possibilidade de exportação de dados

---

### 🗺️ Organização de máquinas por sala
- Estrutura preparada para representar salas em **plano cartesiano**
- Possibilidade de visualizar posição da máquina no ambiente

---

## 🏗️ Arquitetura do projeto

O projeto segue uma arquitetura baseada em **MVVM (Model-View-ViewModel)** com separação clara de responsabilidades.
lib/
├── app/ # Configuração global (tema, rotas)
├── core/
│ └── services/ # Serviços (Firebase, sessão, etc.)
├── data/
│ ├── models/ # Modelos de dados
│ └── repositories/ # Camada de acesso a dados
├── modules/ # Features da aplicação
│ ├── login/
│ ├── home/
│ ├── tickets/
│ ├── rooms/
│ ├── history/
│ └── notifications/
└── main.dart # Entry point


### 📌 Padrões utilizados:
- MVVM  
- Separação por módulos (feature-first)  
- Services centralizados  
- Camada de dados desacoplada  

---

## 🛠️ Tecnologias utilizadas

### 📱 Front-end
- Flutter
- Dart
- Provider (state management)
- Google Fonts
- Flutter SVG

---

### ☁️ Backend (BaaS)
- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Firebase Cloud Messaging

---

### 🔧 Funcionalidades auxiliares
- Google Sign-In
- SharedPreferences
- mobile_scanner (QR Code)
- qr_flutter (geração de QR Code)
- pdf / printing

---

### ⚙️ Cloud Functions
- Firebase Functions
- Node.js
- Firebase Admin SDK

---

## 🔐 Segurança

- Autenticação via Firebase Auth  
- Separação de usuários por tipo  
- Estrutura pronta para regras de segurança no Firestore  
- Isolamento de dados por usuário  

---

## 📈 Diferenciais técnicos

✔️ Projeto baseado em problema real  
✔️ Integração completa com Firebase (Auth + DB + Storage + FCM)  
✔️ Arquitetura MVVM bem definida  
✔️ Uso de QR Code para automação do fluxo  
✔️ Persistência de sessão (UX melhorada)  
✔️ Estrutura modular e escalável  
✔️ Multi-plataforma (Mobile + Web)  

---

## 🚀 Como executar o projeto

### 🔧 Pré-requisitos

- Flutter SDK  
- Dart SDK  
- Android Studio ou VS Code  
- Conta Firebase configurada  

---

### 📥 Clone o repositório

```bash
git clone https://github.com/LucasArgenau/CentralChamados.git
cd CentralChamados

### 📦 Instale as dependências
flutter pub get

🔥 Configure o Firebase

Adicione os arquivos:

Android → google-services.json
iOS → GoogleService-Info.plist
Web → configuração manual
▶️ Execute o projeto
flutter run

☁️ Cloud Functions

cd functions
npm install
npm run serve
npm run deploy

📊 Possíveis evoluções
Dashboard administrativo
Métricas de atendimento
SLA de chamados
Priorização automática
Notificações em tempo real completas
Histórico detalhado (timeline)
Sistema de categorias de problema
🎓 Contexto acadêmico

Projeto desenvolvido na FATEC Rio Preto, aplicando na prática:

Desenvolvimento mobile
Arquitetura de software
Computação em nuvem
UX aplicada a sistemas internos
Automação de processos
🧠 Aprendizados

Durante o desenvolvimento, foram aplicados conceitos como:

Integração com serviços em nuvem (Firebase)
Organização de código em arquitetura escalável
Gerenciamento de estado no Flutter
Persistência local e experiência do usuário
Modelagem de dados para sistemas reais
👨‍💻 Autor

Lucas Ribeiro

💻 GitHub: https://github.com/LucasArgenau

🔗 LinkedIn: https://www.linkedin.com/in/lucasribeiro-0697a5233

⭐ Se esse projeto te chamou atenção

Considere deixar uma ⭐ no repositório!

