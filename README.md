# Task Manager – Projeto 2

**Organiza as tuas tarefas, os teus projetos e o teu dia, com a ajuda do tempo.**

**Alunos:** Letícia Fortes (a22406303) · Lucas Ribeiro (a22407003)
**Unidade curricular:** Sistemas Móveis Empresariais – Universidade Lusófona

---

## Section 1: Project Overview

O **Task Manager** é uma aplicação Flutter de gestão de tarefas que continua o Projeto 1. No Projeto 1 a app já guardava tarefas no Firestore, com filtros, funcionamento offline e o tempo atual de Lisboa. No Projeto 2 transformámo-la numa app com contas de utilizador, dados privados de cada pessoa e funcionalidades do dispositivo.

Cada utilizador entra com email e password ou com a conta Google, e só vê os seus dados: as tarefas, os projetos e as definições ficam guardados em `users/{uid}/…` no Firestore, protegidos por regras de segurança. As tarefas podem ser organizadas em projetos, divididas em subtarefas com barra de progresso e ter imagens anexadas, tiradas com a câmara ou escolhidas da galeria e guardadas no Firebase Storage. O utilizador pode ainda pôr uma foto de perfil.

Para não esquecer nada, cada tarefa pode ter um lembrete com data e hora, que aparece como notificação mesmo com a app fechada. A app também recebe notificações push através do Firebase Cloud Messaging.

A integração com a API Open-Meteo vai além de mostrar o tempo: nas tarefas ao ar livre, a app mostra a previsão para o dia da tarefa, sugere a melhor hora para a fazer e, se estiver previsto mau tempo, propõe mudar a tarefa para o próximo dia com bom tempo. Também é possível escolher a cidade e ver a qualidade do ar. As respostas da API ficam em cache, por isso a app continua a mostrar o tempo sem internet.

Por fim, há um ecrã de definições com modo escuro, a pesquisa de tarefas pelo título, a paginação da lista e o pull-to-refresh.

**🎥 Vídeo de demonstração:** [Ver vídeo no YouTube](https://youtu.be/7CABOv4ohtg)

### Screenshots

| Login | Lista de tarefas | Detalhe da tarefa |
|---|---|---|
| ![Login](docs/screenshots/01_login.png) | ![Lista](docs/screenshots/02_home.png) | ![Detalhe](docs/screenshots/03_detail.png) |

| Formulário (ao ar livre) | Anexos | Lembrete |
|---|---|---|
| ![Formulário](docs/screenshots/04_form.png) | ![Anexos](docs/screenshots/05_attachments.png) | ![Lembrete](docs/screenshots/06_reminder.png) |

| Projetos | Perfil | Definições (modo escuro) |
|---|---|---|
| ![Projetos](docs/screenshots/07_projects.png) | ![Perfil](docs/screenshots/08_profile.png) | ![Definições](docs/screenshots/09_settings_dark.png) |

| Partilha e localização |
|---|
| <img src="docs/screenshots/10_shared_location.png" alt="Partilha e localização" width="300"> |

---
## Section 2: Features

### Funcionalidades implementadas
- **Autenticação:** registo com validação do email, login com email e password, recuperação da password, verificação do email, login com Google, sessão guardada entre reinícios da app e terminar sessão
- **Perfil:** nome, email, forma de login (Google ou Email/Password) e foto de perfil
- **Tarefas:** criar, ver, editar e apagar, com título, descrição, data limite, prioridade (low/medium/high), categoria e projeto
- **Projetos:** criar e apagar projetos e filtrar as tarefas por projeto. Ao apagar um projeto, as tarefas ficam "sem projeto" (escrita em lote)
- **Subtarefas:** dividir uma tarefa em passos, com barra de progresso (transação no Firestore)
- **Anexos:** várias imagens por tarefa, com barra de progresso durante o envio
- **Lembretes:** notificação agendada para a data e hora escolhidas
- **Lembretes por localização:** guardar o local atual numa tarefa (GPS) e receber uma notificação quando o utilizador chega a menos de 200 m de uma tarefa pendente (com a app aberta)
- **Tarefas colaborativas:** partilhar uma tarefa com outro utilizador pelo email; quem a recebe vê-a em **Shared with me** e pode marcá-la como concluída; o dono pode deixar de partilhar
- **Filtros, pesquisa e paginação:** por estado (todas, pendentes, concluídas), categoria e projeto; pesquisa pelo início do título; botão "Load more"; pull-to-refresh
- **Tempo:** cartão do tempo, melhor hora para tarefas ao ar livre, aviso de mau tempo e reagendamento
- **Definições:** modo escuro (System/Light/Dark), cidade do tempo e notificação de teste, guardados no Firestore
- **Funcionamento offline:** as alterações ficam guardadas no dispositivo e são enviadas quando a ligação volta, com aviso quando a gravação ficou só offline

### Funcionalidades nativas
| Opção | O que usamos | Onde |
|---|---|---|
| **A – Câmara e galeria** | `image_picker` (tirar foto ou escolher da galeria, com compressão) | Foto de perfil e anexos das tarefas |
| **E – Notificações** | `flutter_local_notifications` + `timezone` (lembretes agendados) e `firebase_messaging` (push) | Lembretes das tarefas e mensagens do Firebase |
| **Extra – GPS** | `geolocator` (localização atual, posição em tempo real e distância) | Local das tarefas e lembretes por localização |

### Integração com a API
A app usa **3 endpoints da Open-Meteo** (gratuita e sem chave de API):
1. **Previsão do tempo:** tempo atual, previsão por hora e por dia (7 dias)
2. **Pesquisa de cidades:** para escolher a cidade do tempo
3. **Qualidade do ar:** índice europeu (AQI)

Os dados são usados nas tarefas, não só mostrados: o interruptor **Outdoor task** guarda a previsão na tarefa (campo `weather`), o painel do detalhe mostra a **melhor hora** e, com mau tempo, aparece o botão **Reschedule to …**, que muda a data limite para o próximo dia com bom tempo.

### Serviços do Firebase
Firebase Authentication · Cloud Firestore · Firebase Storage · Firebase Cloud Messaging

### Bónus
- **Bónus 1 – Dark Mode:** segue o tema do sistema ou escolha manual, em todos os ecrãs
- **Bónus 2 – Offline Support:** cache da API com SharedPreferences, aviso de modo offline, escritas em fila no Firestore e sincronização automática

---

## Section 3: Architecture

### Estrutura de pastas
```
lib/
├── main.dart                 # Firebase, notificações, providers, tema e AuthWrapper
├── models/                   # Modelos de dados (fromFirestore / toFirestore)
│   ├── task_model.dart
│   ├── project_model.dart
│   ├── subtask_model.dart
│   ├── user_model.dart
│   └── api_model.dart        # Modelos das respostas da Open-Meteo
├── services/                 # Comunicação com o exterior (sem interface)
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   ├── storage_service.dart
│   ├── api_service.dart      # 3 endpoints + cache
│   ├── native_service.dart   # Câmara e galeria
│   └── notification_service.dart
├── providers/                # Estado da app (Provider)
│   ├── auth_provider.dart
│   ├── data_provider.dart
│   ├── settings_provider.dart
│   └── weather_provider.dart
├── screens/                  # Ecrãs
│   ├── auth/                 # login, registo, recuperar password
│   ├── home/                 # lista, projetos, pesquisa
│   ├── detail/               # detalhe e formulário da tarefa
│   ├── profile/
│   └── settings/
├── widgets/
│   ├── common/               # botões, diálogos, loading, erro
│   └── specific/             # cartão da tarefa, subtarefas, anexos, tempo…
└── utils/                    # constantes, validadores, helpers, AppException
firebase_rules/
├── firestore.rules
└── storage.rules
```

### Gestão de estado
Usamos **Provider** com 4 providers:

| Provider | Responsabilidade |
|---|---|
| `AuthProvider` | Utilizador com sessão, login, registo, Google, terminar sessão |
| `DataProvider` | Tarefas, projetos, filtros, paginação, subtarefas, anexos e lembretes |
| `SettingsProvider` | Tema e cidade do tempo (`users/{uid}/settings/preferences`) |
| `WeatherProvider` | Previsão, qualidade do ar e lógica das tarefas ao ar livre |

O `DataProvider` e o `SettingsProvider` dependem do utilizador com sessão (`ChangeNotifierProxyProvider` a partir do `AuthProvider`), e o `WeatherProvider` recebe a cidade do `SettingsProvider`. O `AuthWrapper` usa um `StreamBuilder` sobre `authStateChanges` para mostrar o login ou a lista.

### Padrões de design
- **Separação em camadas:** os ecrãs só falam com os providers, os providers só falam com os services, e só os services falam com o Firebase e a API
- **Widgets reutilizáveis:** recebem os dados por parâmetros e avisam o ecrã por callbacks
- **Singleton:** `NotificationService.instance`
- **Exceções próprias:** `AppException` converte os erros do Firebase e da API em mensagens simples para o utilizador

### Diagrama
```
Screens / Widgets
       │  context.watch / context.read
       ▼
Providers (Auth · Data · Settings · Weather)
       │
       ▼
Services (Auth · Firestore · Storage · Api · Native · Notification)
       │
       ▼
Firebase (Auth, Firestore, Storage, FCM) · Open-Meteo · Dispositivo
```

---

## Section 4: Installation

### Pré-requisitos
- Flutter SDK 3.47.2 (canal stable) com Dart 3.13.2
- Android Studio com um emulador Android (testado num Pixel 8, API 37)
- Uma conta Firebase

### Configurar o Firebase
1. Criar um projeto no [Firebase Console](https://console.firebase.google.com) e ativar o plano Blaze (necessário para o Storage).
2. Adicionar uma app Android com o package `com.example.task_manager_lf_lr` e a impressão digital SHA-1 (necessária para o login com Google).
3. Ativar em **Authentication** os métodos **Email/Password** e **Google**.
4. Criar a base de dados **Firestore** e o **Storage**.
5. Publicar as regras da pasta `firebase_rules/` (Firestore → Regras e Storage → Regras).
6. Gerar o `lib/firebase_options.dart` com `flutterfire configure` e colocar o `google-services.json` em `android/app/`.

> ⚠️ O `firebase_options.dart`, o `google-services.json` e o `GoogleService-Info.plist` **não estão no repositório** (estão no `.gitignore`), porque têm as chaves do projeto.

### Correr a app
```
flutter pub get
flutter run
```

### Ambiente
- A app foi testada em **Android**.
- Para as notificações, o Android 13+ pede autorização na primeira vez que a app abre.

---

## Section 5: Firebase Configuration

### Firestore
```
users/{userId}
  - email, displayName, photoUrl, provider, fcmToken, createdAt, updatedAt
  ├── tasks/{taskId}
  │     - title, titleLower, description, projectId, category
  │     - dueDate, priority (low/medium/high), completed
  │     - attachments (array de URLs do Storage)
  │     - subtasks (array), reminderAt
  │     - outdoor, weather (object, opcional)
  │     - location (geopoint, opcional)
  │     - ownerId, ownerEmail, sharedWith (array de emails)
  │     - createdAt
  ├── projects/{projectId}
  │     - name, color
  └── settings/preferences
        - themeMode, city, latitude, longitude
```
Consultas usadas: `where` (estado e pesquisa pelo título), `orderBy` (data limite), `limit` (paginação), escrita em lote (apagar um projeto), transação (subtarefas) e `collectionGroup('tasks')` com `arrayContains` (tarefas partilhadas comigo).

As tarefas partilhadas continuam na subcoleção do dono (`users/{dono}/tasks/{taskId}`); o email de quem as recebe fica no array `sharedWith`.

### Storage
```
users/{userId}/
  ├── profile/avatar.jpg
  └── tasks/{taskId}/{ficheiro}.jpg
```
Ao apagar uma tarefa, a pasta dela no Storage também é apagada. Ao remover um anexo, o ficheiro é apagado.

### Regras de segurança
- **Firestore:** cada utilizador só lê e escreve em `users/{o seu uid}/…`. As tarefas são validadas (título com 3 a 200 caracteres, prioridade `low`/`medium`/`high`, `dueDate` do tipo timestamp, `completed` booleano) e os projetos também (nome com 1 a 50 caracteres). Tudo o resto está bloqueado.
- **Tarefas partilhadas:** quem tem o seu email no `sharedWith` de uma tarefa pode lê-la e só pode alterar o campo `completed`.
- **Storage:** só o dono vê, envia e apaga ficheiros da sua pasta `users/{uid}/`. Só são aceites imagens com menos de 5 MB.

As regras estão em `firebase_rules/firestore.rules` e `firebase_rules/storage.rules` e foram publicadas na consola do Firebase.

---

## Section 6: API Documentation

**API:** [Open-Meteo](https://open-meteo.com) – gratuita, sem chave de API.

| # | Endpoint | Para quê |
|---|---|---|
| 1 | `https://api.open-meteo.com/v1/forecast` | Tempo atual, previsão por hora e por dia |
| 2 | `https://geocoding-api.open-meteo.com/v1/search` | Pesquisar cidades pelo nome |
| 3 | `https://air-quality-api.open-meteo.com/v1/air-quality` | Índice europeu de qualidade do ar |

**Cache e erros:** cada resposta fica guardada com SharedPreferences. Se tiver menos de 30 minutos, a API nem é chamada. Se a API falhar (sem internet, erro 429 por excesso de pedidos ou erro do servidor), a app usa a última resposta guardada e mostra "Offline – saved data from …".

### Exemplos de respostas (resumidos)

**1. Previsão**
`/v1/forecast?latitude=38.72&longitude=-9.14&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=7`
```json
{
  "current": { "temperature_2m": 14.2, "weather_code": 2 },
  "daily": {
    "time": ["2026-12-22", "2026-12-23"],
    "weather_code": [2, 61],
    "temperature_2m_max": [15.9, 13.1],
    "temperature_2m_min": [11.8, 10.4],
    "precipitation_probability_max": [5, 80]
  }
}
```

**2. Pesquisa de cidades**
`/v1/search?name=Porto&count=5`
```json
{
  "results": [
    { "name": "Porto", "latitude": 41.15, "longitude": -8.61,
      "country": "Portugal", "admin1": "Porto" }
  ]
}
```

**3. Qualidade do ar**
`/v1/air-quality?latitude=38.72&longitude=-9.14&current=european_aqi`
```json
{ "current": { "european_aqi": 25 } }
```

---

## Section 7: Technologies

| Tecnologia | Versão |
|---|---|
| Flutter | 3.47.2 (stable) |
| Dart | 3.13.2 |
| firebase_core | 4.15.2 |
| firebase_auth | 6.7.1 |
| cloud_firestore | 6.10.2 |
| firebase_storage | 13.6.1 |
| firebase_messaging | 16.7.1 |
| google_sign_in | 6.3.0 |
| provider | 6.1.5+1 |
| http | 1.6.0 |
| image_picker | 1.2.4 |
| flutter_local_notifications | 23.2.0 |
| timezone | 0.11.2 |
| shared_preferences | 2.5.6 |
| geolocator | 14.0.1 |

**Serviços do Firebase:** Authentication, Cloud Firestore, Storage e Cloud Messaging.
**Funcionalidades nativas:** câmara e galeria; notificações locais, agendadas e push; GPS.

---

## Section 8: Challenges & Solutions

| Desafio | Solução |
|---|---|
| Separar os dados de cada utilizador | Passámos as tarefas para `users/{uid}/tasks` e o `DataProvider` passou a receber o UID através de um `ChangeNotifierProxyProvider` |
| Notificações agendadas no Android recente | O `flutter_local_notifications` obrigou a usar `compileSdk 37`, a ativar o *core library desugaring* e a declarar os recetores no `AndroidManifest.xml` |
| Gravações sem internet que nunca terminavam | Pusemos um tempo limite de 10 segundos: se não chegar ao servidor, a alteração fica guardada no dispositivo e a app avisa que está offline |
| Ficheiros órfãos no Storage | Ao apagar uma tarefa, apagamos também a pasta dela no Storage. Ao remover um anexo, apagamos o ficheiro |
| `setState` que devolvia um `Future` na pesquisa de cidades | Trocámos a seta (`=>`) por chavetas, para o `setState` só guardar o `Future` |
| Usar o `context` depois de um `await` | Passámos a ler os providers antes dos `await`, e o `flutter analyze` deixou de mostrar avisos |
| Ler tarefas de outros utilizadores sem abrir os dados de todos | Usámos `collectionGroup('tasks')` com `arrayContains` no `sharedWith` e uma regra que só deixa ler as tarefas onde está o email de quem pede |
| Não repetir o aviso de localização | Guardamos as tarefas de que o utilizador já está perto e só avisamos quando ele **chega** perto de uma tarefa nova |
| Não publicar as chaves do Firebase | Os ficheiros de configuração estão no `.gitignore` e foram partilhados entre nós de forma privada |

**O que aprendemos:** organizar uma app em camadas (services, providers, screens, widgets), proteger os dados com regras de segurança, trabalhar com funcionalidades do dispositivo e usar uma API como parte do funcionamento da app, e não só para mostrar informação.

---

## Section 9: Future Enhancements

### Com mais tempo, acrescentaríamos
- **Lembretes por localização em segundo plano:** avisar mesmo com a app fechada (geofencing)
- **Mapa:** escolher o local da tarefa num mapa
- **Partilhar projetos:** partilhar um projeto inteiro e deixar quem recebe editar as tarefas
- **Ações nas notificações:** por exemplo, "Marcar como concluída" diretamente na notificação
- **Várias línguas:** português e inglês, com seletor nas definições
- **Pesquisa avançada:** pesquisa em todo o texto, histórico e sugestões

### Limitações conhecidas
- A pesquisa encontra tarefas pelo **início** do título.
- A previsão do tempo só cobre os **próximos 7 dias**.
- Os lembretes por localização só funcionam com a **app aberta**.
- Quem recebe uma tarefa partilhada só a pode **concluir**, não a pode editar.
- A app foi testada apenas em **Android**.

---

## Section 10: Credits

- **API:** [Open-Meteo](https://open-meteo.com) – previsão do tempo, geocoding e qualidade do ar
- **Firebase:** [documentação do Firebase para Flutter](https://firebase.google.com/docs/flutter/setup)
- **Pacotes:** documentação em [pub.dev](https://pub.dev) (`flutter_local_notifications`, `firebase_messaging`, `image_picker`, `shared_preferences`)
- **Laboratórios** da unidade curricular de Sistemas Móveis Empresariais (Firebase Authentication e Google Sign-In; Firebase Storage e foto de perfil)
- **Ícones:** Material Icons (incluídos no Flutter)
