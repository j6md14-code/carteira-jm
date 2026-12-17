# Status de execução — Carteira JM

Atualizado em 17/12/2026.

## Resultado desta rodada

- A branch `reestruturacao/auditoria-inicial` está 13 commits à frente de `main` e 0 atrás. A `main` permanece intacta.
- O projeto Supabase atual está ativo e saudável, no plano Free, região `us-west-2`, PostgreSQL 17.11.
- Nenhuma alteração foi aplicada ao banco de produção nesta rodada.
- Nenhuma Edge Function foi substituída e nenhum deploy foi realizado.
- O trabalho de auditoria foi ampliado com leitura direta de policies RLS, funções privilegiadas, Storage, funções Edge e avisos do Supabase.

## Custo para ambiente temporário

A organização Supabase consultada está no plano Free. A ferramenta de cotação retornou:
- Novo projeto vazio: US$ 0,00/mês. Isso não clona dados nem configurações e, portanto, não serve como prova de restauração.
- Branch temporária de banco: US$ 0,01344 por hora, aproximadamente US$ 0,32 por 24 horas e US$ 9,80 por 30 dias se permanecer ativa continuamente.

A branch não foi criada porque esse custo recorrente precisa ser expressamente aceito depois de informado. Além disso, a branch criada pelo mecanismo disponível recebe migrations, mas não carrega os dados de produção; ela permite validar migrations e estrutura, não comprovar restauração integral dos dados/Storage.

## Achados técnicos confirmados nesta rodada

### Segurança e autorização

- RLS está habilitado nas tabelas públicas examinadas.
- `registros` possui políticas de equipe que chamam `pode_acessar(user_id)`.
- `painel` ainda usa allowlist de e-mails em policies; isso não é um modelo de autorização adequado para SaaS multiempresa.
- `imovel_fotos`, WhatsApp e objetos do Storage autorizam acesso com base no usuário titular e na tabela `equipe`; precisam migrar juntos para organização/tenant.
- `finance_hub_members` e `finance_hub_state` são compartilhados por escopos fixos (`joao`, `laura`, `home`) e pertencem a outro módulo. Não devem ser alterados sem decisão de produto e análise de dependências.
- As funções `finance_hub_can_access(text)`, `finance_hub_is_admin()` e `pode_acessar(uuid)` são SECURITY DEFINER. O linter detecta que as duas funções Finance Hub também podem ser executadas por anon; não foram revogadas porque as dependências do outro módulo ainda precisam ser verificadas.
- A proteção do Supabase Auth contra senhas vazadas está desativada, conforme advisor. A mudança de Auth não foi aplicada por não haver ferramenta de configuração verificada nesta sessão.

### Performance

- O advisor aponta duas foreign keys sem índice: `equipe.membro` e `finance_hub_state.updated_by`.
- O advisor aponta políticas com avaliação repetida de função em `painel` e `finance_hub_members`.
- Há três índices WhatsApp sem uso estatístico observado. Não foram removidos, pois ausência de uso na janela observada não prova inutilidade.

### Storage e cópias

- Existe bucket `property-photos`, público, limite de 5 MB, MIME JPEG/PNG/WEBP.
- As políticas de Storage limitam escrita/alteração/exclusão a titular ou equipe, mas os arquivos públicos podem ser acessados por URL. Uma migração para tenant deve preservar compatibilidade e revisar URLs públicas.
- O backup JSON do CRM não inclui os objetos do Storage, tabelas de conversas, configurações Auth, funções Edge, policies nem segredos. Ele é exportação parcial de dados de negócio, não backup integral.
- O Supabase documenta que backups de banco não incluem objetos do Storage. O plano Free recomenda exportação manual e backups externos; não há backup diário gerenciado incluído por padrão.

## Por que o multi-tenant ainda não foi aplicado

A aplicação atual não tem uma fronteira única de organização:
- `registros` usa `user_id`;
- fotos e WhatsApp usam `owner_user_id`;
- painel usa e-mails fixos;
- conversas de IA usam `user_id`;
- funções Edge têm estratégias de autenticação diferentes e algumas usam configuração global como `CRM_USER_ID`.

Adicionar somente `organization_id` às tabelas não resolve o isolamento. É necessário migrar dados existentes, adaptar cada policy, atualizar consultas/cache no navegador, Storage, Realtime, funções Edge, webhooks, integrações externas e testes com duas organizações independentes. Uma migração parcial poderia expor dados entre clientes ou interromper a operação atual.

## Critérios para declarar concluído

1. Backup verificável do PostgreSQL e cópia dos objetos do Storage.
2. Restauração em ambiente separado e conferência de contagens, vínculos e arquivos.
3. Migrações versionadas, testadas e com rollback documentado.
4. Duas organizações de teste sem qualquer leitura ou escrita cruzada, incluindo tentativa de adulterar IDs no cliente.
5. Testes dos papéis owner/admin/manager/agent/viewer e convites.
6. Todas as Edge Functions e webhooks identificam tenant por vínculo autenticado, nunca por ID arbitrário do payload.
7. Testes de regressão das telas e integrações atuais.
8. Onboarding, planos, assinatura, cobrança, limites de uso, cancelamento e inadimplência implementados e testados.
9. Exportação e exclusão de dados por organização, auditoria e documentação LGPD.
10. Aprovação explícita para merge em `main` e deploy.

## Próximo bloqueio objetivo

Para testar migrations com segurança, é necessário aprovar a branch temporária cotada em US$ 0,01344/h (cerca de US$ 9,80 por 30 dias de uso contínuo). Para provar restauração real, também será necessário obter uma cópia exportável do banco e dos objetos do Storage; a branch isolada não substitui esse processo.

Até que a cópia/restauração seja comprovada, não aplicar mudanças estruturais no banco atual.


## Atualização de 17/12/2026 — fechamento da Etapa 1

- As 14 capturas visuais foram recebidas e examinadas: Dashboard (2), Leads, Clientes, Conversas IA, WhatsApp, Scripts, Imóveis, Vendas, Campanhas e gastos, Estúdio IA (2), Agenda e Relatórios. Configurações não foi enviada como captura; a avaliação visual dessa tela permanece pendente.
- A auditoria visual e de arquitetura foi incorporada ao capítulo 11 a 13 de AUDITORIA-TECNICA.md.
- A branch de trabalho agora contém o registro da auditoria visual e continua isolada da main. Nenhum deploy, merge ou alteração em main foi realizado.
- O código original index.html permanece sem alteração nesta rodada.
- A consulta somente leitura confirmou os seguintes totais no banco conectado: registros — 23 leads, 6 imóveis, 34 gastos e 2 configurações; tabelas auxiliares — 2 fotos de imóveis, 96 conversas WhatsApp, 1.950 mensagens WhatsApp, 56 conversas NEXO IA, 158 mensagens NEXO IA, 2 vínculos de equipe e 148 linhas na tabela painel. Esses números são fotografia do momento da consulta e não devem ser tratados como métricas permanentes.
- Foram listadas 10 Edge Functions ativas no projeto, incluindo CRM, WhatsApp, sincronização Meta, painel e recursos NEXO. A presença/estado ACTIVE não comprova execução ponta a ponta.
- Os advisors atuais confirmam alertas: duas funções Finance Hub SECURITY DEFINER executáveis por anon/authenticated; função pode_acessar executável por authenticated; proteção contra senhas vazadas desativada; pg_net no schema public; duas foreign keys sem índice; cinco policies com avaliação repetida de auth; três índices WhatsApp sem uso estatístico observado. Nenhuma dessas configurações foi modificada.
- A tela Configurações não foi capturada; responsividade em dispositivos reais, testes de navegador, CRUD ponta a ponta, WhatsApp real, upload/exclusão de fotos e restauração integral continuam pendentes.
- A exportação JSON do CRM continua sendo backup parcial, não uma cópia completa do banco e Storage.
- Escopo confirmado: uso pessoal do CRM nesta fase. SaaS multiempresa, imobiliárias externas, assinatura, cobrança e onboarding comercial não serão implementados.
- Orçamento adicional permanece R$ 0,00. Nenhuma branch temporária paga, projeto novo, upgrade ou serviço foi contratado.

**Conclusão:** Etapa 1 concluída como auditoria estática, visual (14 capturas) e arquitetura de referência, com limitações e testes pendentes explicitados. A próxima etapa é a definição da identidade visual, sem iniciar alterações na interface até autorização do usuário.
