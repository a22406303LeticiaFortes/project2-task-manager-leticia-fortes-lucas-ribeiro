# Task Manager – Projeto Intercalar

**Alunos:** Letícia Fortes (a22406303) · Lucas Ribeiro (a22407003)

Aplicação Flutter de gestão de tarefas, com Firebase Firestore para guardar os dados na cloud em tempo real.

## Funcionalidades
- Criar, ver, editar e apagar tarefas (título, descrição, prazo, prioridade e categoria)
- Marcar tarefas como concluídas ou pendentes
- Filtrar por estado (Todas, Pendentes, Concluídas) e por categoria
- Funciona sem internet: as alterações ficam guardadas no dispositivo e sincronizam quando a ligação volta
- Tarefas com o prazo ultrapassado aparecem a vermelho
- Sincronização em tempo real com o Firestore (StreamBuilder)
- Meteorologia atual de Lisboa, para ajudar a planear tarefas ao ar livre

## Estrutura do Projeto
- `models/task.dart` – Modelo da tarefa, com `fromFirestore` / `toFirestore`
- `services/firestore_service.dart` – Operações CRUD e queries ao Firestore (`orderBy`, `where`, `limit`)
- `services/weather_service.dart` – Pedido HTTP à API de meteorologia
- `providers/task_provider.dart` – Estado global da app com Provider (filtros e CRUD)
- `screens/list_screen.dart` – Lista de tarefas, filtros e meteorologia
- `screens/add_edit_screen.dart` – O mesmo formulário para criar e editar tarefas
- `screens/detail_screen.dart` – Detalhe da tarefa, com editar, apagar e marcar como concluída
- `widgets/custom_widgets.dart` – Widgets e diálogos reutilizáveis

## API Externa
**Open-Meteo** – `https://api.open-meteo.com/v1/forecast?latitude=38.72&longitude=-9.14&current_weather=true`

Escolhemos a Open-Meteo porque é a API sugerida no enunciado para o tema Task Manager, é gratuita e não precisa de chave. A app mostra o tempo atual em Lisboa e indica se é um bom dia para tarefas ao ar livre. Se o pedido falhar (sem internet ou resposta inválida), aparece "Weather unavailable" com um botão "Retry".

## Como Correr
1. `flutter pub get`
2. Correr num emulador ou dispositivo Android (o Firebase está configurado para Android). 