# IA Etiquetas

Aplicativo Flutter para criação, edição e impressão de etiquetas.

## Login

O aplicativo usa `https://iaetiqueta.com.br/api/v1` por padrão. Para apontar
para outra instalação do backend, informe a URL da API na compilação:

```sh
flutter run --dart-define=API_BASE_URL=https://servidor.example.com/api/v1
```

O login envia `origem: app`: o usuário precisa estar ativo, ter acesso ao app
e ter confirmado o e-mail. Quando a autenticação em duas etapas estiver
habilitada, o código enviado por e-mail deve ser informado no aplicativo.
Em Flutter Web, o servidor também precisa permitir a origem do site via CORS.
A sessão atual fica em memória e não é restaurada após fechar o aplicativo.
