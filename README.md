# SysMec · app Flutter (esqueleto inicial)

Aplicativo único para celular e desktop, offline-first, que fala com o projeto
**SysMec SP** do Supabase (região São Paulo). Esta primeira versão entrega:

- **Login** (e-mail e senha) e **primeiro acesso**: criar a oficina (vira admin) ou
  entrar com convite (código ou token do link).
- **Perfil por função** (admin, atendente, mecânico): a tela inicial mostra só os
  módulos que a função pode usar. O perfil fica guardado no aparelho, então o app
  abre sem internet.
- **Banco local (Drift/SQLite)** com fila de saída (outbox).
- **Motor de sincronização**: envia a fila em ordem, recebe mudanças por cursor
  (`updated_at`) e roda ao abrir, ao voltar a conexão, a cada minuto e após cada gravação.
- **Primeira entidade sincronizada: Clientes** (lista, busca, cadastro, edição e
  exclusão lógica).

Os demais módulos aparecem como "Em breve".

> **Importante:** este código foi escrito e checado quanto à sintaxe, mas **não foi
> compilado nem executado**, porque o ambiente onde foi gerado não tem o Flutter.
> Espere pequenos ajustes de versão de pacotes na primeira compilação.

## Como rodar

Requisitos: Flutter 3.24 ou superior.

```bash
cd sysmec_app

# 1) gera as pastas de plataforma (android, ios, windows...) sem tocar em lib/ e pubspec.yaml
flutter create --org br.com.wsys --project-name sysmec --platforms=android,ios,windows,macos,linux .
rm -f test/widget_test.dart          # teste de exemplo criado pelo flutter create

# 2) dependências e código gerado do Drift
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# 3) testes (usam SQLite em memória)
flutter test

# 4) rodar apontando para o Supabase (env.json já traz a URL e a chave pública)
flutter run --dart-define-from-file=env.json
```

No VS Code, use a configuração **SysMec (env.json)** para iniciar a depuração com as mesmas definições.

### Ajustes de plataforma

- **Android (release):** adicione no `android/app/src/main/AndroidManifest.xml`
  `<uses-permission android:name="android.permission.INTERNET"/>`.
- **macOS:** habilite `com.apple.security.network.client` nos arquivos `.entitlements`.
- **Windows e Linux:** confira na documentação do Drift o requisito da biblioteca SQLite
  para desktop.

## Configuração no painel do Supabase

Em **Authentication → Providers → Email**:

- Durante os testes, desligue "Confirm email" para entrar logo após criar a conta.
- Antes de convidar usuários de verdade, configure um **SMTP próprio** e ligue a
  confirmação de e-mail de novo.

A chave em `env.json` é a **publishable** (pública por desenho): quem protege os dados
são as regras de acesso (RLS) do banco. **Nunca** coloque a chave `service_role` no app.

## Estrutura

```
lib/
├─ main.dart                      inicializa o Supabase e o Riverpod
├─ app/app.dart                   MaterialApp e temas
├─ core/
│  ├─ config/env.dart             URL e chave via --dart-define
│  ├─ providers.dart              cliente Supabase e banco local
│  ├─ database/app_database.dart  tabelas Drift: clientes, fila de envio, cursores
│  └─ sync/                       motor de sincronização, providers e ícone de status
└─ features/
   ├─ auth/                       login, onboarding, perfil, sair
   ├─ home/                       lista de módulos por função
   └─ clientes/                   repositório, lista e formulário
test/clientes_repository_test.dart
```

## Como a sincronização funciona (contrato com o banco)

1. **Toda gravação** vai para o SQLite e, na mesma transação, para a fila de saída.
2. **Envio:** `INSERT` com "ignorar duplicados" e `UPDATE` só com os campos alterados,
   sempre na ordem da fila. Erro de rede interrompe a rodada e tenta de novo depois.
   Erro de regra ou permissão marca a operação como `erro` (sem travar o resto) e
   aparece no ícone de nuvem.
3. **Recebimento:** busca `updated_at > cursor` (com margem de 2 minutos no início de
   cada rodada), em páginas de 500. Registros apagados chegam com `deleted_at`.
4. Registros com alteração local pendente **não são sobrescritos** pelo servidor.
5. **Nunca enviados:** `created_at`, `updated_at`, `numero`, saldos de estoque, totais e
   colunas geradas (o servidor define ou ignora).
6. Ao **sair da conta**, o banco local é apagado (avisa antes se houver alterações não
   enviadas).

## Limitações conhecidas deste esqueleto

- Só clientes sincroniza; novas entidades repetem o mesmo padrão (tabela Drift,
  repositório com outbox e bloco de recebimento no motor).
- Se um **insert** for rejeitado (`erro`), edições posteriores do mesmo registro
  também falham; falta uma tela para revisar e reenviar operações com erro.
- Usuário desativado: o banco já aceita o envio das pendências por 8 dias
  (`enviar_alteracoes_pendentes`), mas o app ainda não chama essa função.
- Convite por **link** (deep link) ainda não está ligado: por enquanto o usuário cola
  o código ou o token na tela de onboarding.
- Navegação simples (`Navigator`); o `go_router` entra quando houver mais telas.

## Próximos passos sugeridos

1. Veículos (depende de clientes) e ordens de serviço com itens.
2. Peças e estoque (somente leitura no app; o saldo vem do servidor).
3. Recebimentos, comissões e vendas de balcão.
