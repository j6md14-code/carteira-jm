# Auditoria técnica inicial — Carteira JM

**Escopo:** revisão estática do código versionado e inspeção somente leitura do projeto Supabase associado.  
**Branch de trabalho:** `reestruturacao/auditoria-inicial`  
**Produção:** nenhuma alteração foi aplicada. Nenhuma tabela, registro, política, função, segredo ou configuração de produção foi modificada.

## 1. Arquitetura observada

- Aplicação principal concentrada em `index.html` (HTML, CSS e JavaScript no mesmo arquivo).
- Publicação documentada por GitHub Pages.
- PWA com `manifest.webmanifest` e `sw.js`.
- Cliente Supabase JS v2 carregado por CDN.
- Persistência principal em `public.registros`, com coleções `leads`, `imoveis`, `gastos`, `config` e `vendas`.
- Recursos auxiliares observados no projeto Supabase: fotos de imóveis, conversas e mensagens WhatsApp, equipe e painel financeiro.

## 2. Correção realizada nesta branch

O arquivo `supabase-setup.sql` estava desatualizado: a constraint de `colecao` permitia apenas `leads`, `imoveis`, `gastos` e `config`, embora o CRM atual também use `vendas`.

A constraint do banco conectado foi consultada e já permite `vendas`. Portanto, **não havia falha comprovada no banco de produção**; a divergência estava no script de instalação para ambientes novos ou reconstruídos.

O script foi atualizado nesta branch para:
- incluir `vendas`;
- verificar coleções inesperadas antes de substituir a constraint;
- manter a execução repetível;
- preservar os registros existentes;
- recriar as políticas RLS e garantir a publicação de `registros` no Realtime, como já fazia a versão anterior.

O script continua sendo apenas a configuração mínima de `public.registros`. Ele não cria todo o ecossistema de fotos, WhatsApp, painel ou Edge Functions.

## 3. Estruturas de dados identificadas

- `registros`: tabela principal com leads, imóveis, gastos, configurações e vendas.
- `painel`: estrutura separada que contém registros financeiros; não deve ser mesclada com `registros` sem rastrear origem, sincronização e regras de negócio.
- `imovel_fotos` e Storage `property-photos`: persistência de fotos.
- `whatsapp_conversations` e `whatsapp_messages`: conversas e mensagens.
- `equipe`: estrutura de equipe/permissões.

Contagens consultadas em `registros`: 23 leads, 6 imóveis, 34 gastos e 2 configurações. A constraint atual também aceita vendas, mas não havia linhas de vendas nessa contagem.

## 4. Segurança e configuração

- RLS estava habilitado nas tabelas públicas examinadas.
- Foram encontradas políticas de acesso por proprietário/equipe nas estruturas do CRM.
- O bucket `property-photos` está público, com limite de 5 MB e tipos JPG, PNG e WEBP. Confirmar se todas as imagens armazenadas são destinadas à divulgação pública.
- As Edge Functions centrais examinadas aplicam verificações de sessão, autorização ou assinatura conforme sua finalidade.
- Duas funções `finance_hub_*` com `SECURITY DEFINER` aceitam execução por `anon` e/ou `authenticated`. Como podem pertencer ao Finance Hub que compartilha o projeto, não foram alteradas. É necessário confirmar dependências e autorização antes de restringir.
- A proteção contra senhas vazadas aparece desativada; avaliar habilitação em ambiente de teste antes de ativar.
- A extensão `pg_net` está no schema `public`; mudança de schema é melhoria de baixa prioridade e requer análise de dependências.
- A existência de uma chave pública no frontend é esperada no modelo Supabase, desde que RLS e políticas estejam corretas. Chaves secret/service-role não devem ser colocadas no navegador.

## 5. Edge Functions e sinais operacionais

Funções implantadas observadas: `crm-chat`, `crm-creative`, `meta-sync`, `zapclaw-send`, `zapclaw-webhook` e `painel-sync`.

Nos logs consultados para a janela de 24 horas havia respostas HTTP 200 em chamadas de webhook WhatsApp, sincronização Meta e painel, além de chamadas de outra função no mesmo projeto. Isso indica atividade e respostas HTTP bem-sucedidas; **não equivale a teste funcional ponta a ponta**.

## 6. Testes ainda não executados

Os seguintes fluxos exigem ambiente isolado, credenciais de teste e/ou interação real com o aplicativo:
- autenticação, logout e recuperação de senha;
- CRUD de lead, imóvel, gasto e venda;
- upload, leitura e exclusão de fotos;
- sincronização em dois dispositivos;
- envio e recebimento real de WhatsApp;
- geração de conteúdo pelas ferramentas de IA;
- exportação, restauração e integridade de backup;
- responsividade em dispositivos e navegadores reais.

Não foram simulados resultados desses testes e nenhum dado real foi usado como massa de teste.

## 7. Próximas correções recomendadas antes da etapa visual

1. Criar um projeto Supabase de staging separado, sem copiar dados pessoais de clientes.
2. Aplicar e validar o script atualizado nesse ambiente isolado.
3. Montar massa sintética e executar os testes de autenticação, CRUD, fotos, Realtime, WhatsApp, IA e backup.
4. Mapear a relação entre `registros` e `painel`, incluindo a função `painel-sync`, antes de qualquer refatoração financeira.
5. Confirmar a finalidade pública do bucket e revisar as funções `finance_hub_*` antes de alterar permissões.
6. Só então iniciar a modernização visual do Dashboard, preservando os contratos de dados e as integrações existentes.

## 8. Limites desta auditoria

Esta etapa foi uma auditoria estática e de metadados/consultas somente leitura. Não foi pentest, não incluiu execução automatizada completa no navegador e não certifica ausência de vulnerabilidades. O ambiente de staging e as credenciais de teste ainda não foram criados.
