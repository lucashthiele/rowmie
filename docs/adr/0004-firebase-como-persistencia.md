# 0004 — Firebase (Firestore + Auth anônimo) como camada de persistência

**Status:** aceito (substitui a decisão original de "sem backend/nuvem" e de SwiftData como armazenamento). O login anônimo e o modo local-only foram substituídos pela [ADR 0007](0007-login-obrigatorio.md); o Firestore continua.

## Contexto

O app é de uso pessoal e era local-only. Com a distribuição por conta Apple gratuita ([ADR 0003](0003-conta-apple-gratuita.md)) o app é reinstalado a cada 7 dias, e dados só locais ficam frágeis. O usuário decidiu usar o Firebase como persistência.

## Decisão

- **Cloud Firestore** guarda os dados em `users/{uid}/…`; o cache offline do SDK mantém o app utilizável sem rede.
- **Firebase Auth anônimo** identifica o dispositivo sem exigir login (Sign in with Apple exige conta paga).
- Features dependem do protocolo `DocumentStore` (`rowmie/Cloud/`), nunca do Firebase diretamente. Há duas implementações: `FirestoreDocumentStore` e `LocalDocumentStore` (arquivos JSON em Application Support).
- Sem `GoogleService-Info.plist` no bundle, ou se o login falhar em 5 s, o app roda em modo **local-only** com `LocalDocumentStore`.
- Coleções: `plan/current`, `workouts/{id}`, `athlete/{profile|referencePace|settings}`. Regras em `firebase/firestore.rules`.

## Consequências

- O uid anônimo fica no Keychain do iPhone. Ele costuma sobreviver a uma reinstalação, mas não há garantia, e trocar de aparelho gera outro uid (os dados antigos ficam inacessíveis). Mitigação futura: vincular uma credencial (e-mail, Google) à conta anônima.
- O Backup em JSON no app Arquivos continua no escopo como exportação independente do Firebase.
- Os dados de saúde (FC, treinos) passam a sair do aparelho para a nuvem do usuário.
