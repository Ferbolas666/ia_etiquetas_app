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

## Modelos de etiquetas

A aba Modelos consulta `/modelos-etiqueta/minha-cozinha` com o token da sessão e apresenta
os modelos da cozinha vinculada ao usuário, incluindo os inativos. Uma conta
sem cozinha vinculada não possui modelos disponíveis. A lista pode ser
atualizada, pesquisada e filtrada por situação.

A rota nova exige publicar a alteração correspondente no backend. Ela filtra
por cozinha no servidor; as rotas já existentes do site não foram alteradas e
não aplicam essa restrição.

Ao tocar no ícone de impressão de um modelo ativo, o app abre o editor com os
campos do layout. A prévia pode ser atualizada com os valores digitados; ao
imprimir, o app gera ZPL e envia para `/impressoras/{id}/imprimir-agente`, usando
a impressora vinculada ao modelo e a sessão atual. O agente precisa estar
disponível, e a impressão direta pelo app é compatível com modelos em ZPL.
