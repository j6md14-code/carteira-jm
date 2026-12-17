# Avaliação de prontidão SaaS — Carteira JM

**Status:** diagnóstico somente leitura  
**Branch:** `reestruturacao/auditoria-inicial`  
**Produção:** nenhuma alteração executada  
**Objetivo:** preparar a Carteira JM para comercialização por assinatura e múltiplas contas/organizações, preservando os dados atuais.

## 1. Conclusão executiva

A Carteira JM já tem uma base útil para evoluir: autenticação Supabase, separação de registros por usuário proprietário, equipe, políticas RLS e funções Edge. Porém, **a arquitetura atual não está pronta para SaaS multi-tenant**. O modelo é centrado em um usuário-proprietário e em compartilhamento por equipe; não há um conceito central de organização/tenant nem controle de plano/assinatura.

A recomendação é evoluir em etapas, sem criar agora um segundo ambiente e sem alterar o banco de produção nesta fase de diagnóstico. O CRM continua sendo usado no projeto atual. Antes de qualquer migração de dados ou mudança de RLS, será necessário gerar e validar um backup recuperável.

## 2. Evidências verificadas

### Aplicação e autenticação
- O frontend é um arquivo HTML grande, com Supabase JS carregado no navegador.
- O login atual usa `signInWithPassword`.
- O fluxo de interface é de login, não de cadastro/autoatendimento; o guia `LEIA-ME.md` orienta manter o cadastro de novos usuários desativado.
- Após autenticação, o app define `donoId` como o usuário autenticado e pode substituí-lo pelo dono da equipe.
- A associação de equipe é consultada em `public.equipe`; o cache local também armazena o `donoId` associado à sessão.
- Os dados principais são carregados de `public.registros` filtrando por `user_id = donoId`.

### Estrutura atual do banco
- `registros`: chave primária composta `(user_id, id)`; `user_id` referencia `auth.users`; coleções incluem leads, imóveis, gastos, config e vendas.
- `imovel_fotos`: usa `owner_user_id` ligado a `auth.users`.
- `whatsapp_conversations` e `whatsapp_messages`: usam `owner_user_id`.
- `equipe`: relaciona dono e membro, ambos usuários do Supabase.
- `painel`: estrutura separada de `registros`, sem coluna de usuário/tenant; as políticas consultadas usam uma lista fixa de e-mails.
- Tabelas de conversas de IA usam `user_id` ligado ao usuário autenticado.

### Segurança e RLS
- RLS está habilitado nas tabelas públicas examinadas.
- As políticas de `registros` chamam a função `pode_acessar(user_id)`, compatível com o atual modelo de dono/equipe.
- Fotos e WhatsApp usam regras baseadas em proprietário e associação em `equipe`.
- As políticas de `painel` usam e-mails fixos, o que não é compatível com onboarding dinâmico de assinantes.
- Foram identificadas funções `SECURITY DEFINER` em `public` (`pode_acessar` e duas funções Finance Hub). Precisam de revisão específica de privilégios, `EXECUTE`, validação interna de identidade e dependências antes de qualquer alteração. Não foram modificadas.
- A arquitetura atual não oferece, por si só, uma fronteira consistente por organização em todas as tabelas e funções.

### Backup e restauração — código inspecionado
- `Baixar backup completo` exporta JSON versão 2 com leads, imóveis, gastos, vendas, config e scripts.
- A restauração valida a estrutura básica, monta linhas para o usuário proprietário atual e faz upsert em lotes de 200.
- A restauração **não apaga registros que não estejam no arquivo**; portanto, é uma mesclagem/upsert, não uma restauração exata por substituição.
- O JSON não inclui fotos/objetos do Storage, conversas e mensagens do WhatsApp, nem histórico das conversas de IA.
- A cópia recuperada por `recuperar.html` também se limita ao cache local das coleções principais.
- O botão registra a data do último backup após iniciar o download; isso não comprova que o arquivo foi guardado externamente ou que a restauração funciona.
- Nenhum teste real de backup/restauração foi executado nesta auditoria. O procedimento de recuperação ainda precisa ser testado com cópia segura.

## 3. Lacunas para vender por assinatura

1. **Tenant/organização:** não existe entidade central que represente a conta pagante (corretor individual, equipe ou imobiliária).
2. **Membros e papéis:** `equipe` atende o compartilhamento atual, mas não define papéis/permissões completos por organização.
3. **Isolamento de dados:** dados estão distribuídos entre tabelas com `user_id`, `owner_user_id`, `conversation_id` e uma tabela `painel` com políticas por e-mail. Será preciso unificar o escopo de autorização.
4. **Onboarding:** falta fluxo seguro de criação de conta, criação/aceite de organização e convite de membros.
5. **Assinaturas:** não há camada de planos, status de assinatura, período de teste, limites, cobrança, inadimplência e cancelamento.
6. **Integrações por cliente:** tokens, números de WhatsApp, contas Meta e configurações de IA precisam ser vinculados ao tenant correto e armazenados exclusivamente no backend/Secrets, nunca em dados públicos do frontend.
7. **Arquivos:** caminhos e políticas do Storage precisam incluir tenant e validar autorização também no acesso ao objeto.
8. **Operação e suporte:** faltam trilhas de auditoria administrativas, exclusão/exportação de dados por tenant, retenção, limites de uso e mecanismos de suporte sem acesso indevido aos dados dos clientes.
9. **Backup:** o backup atual é parcial para o produto inteiro e não oferece política comprovada de recuperação por tenant.

## 4. Arquitetura-alvo recomendada

### Entidades principais
- `organizations`: tenant, proprietário, nome, slug, estado e datas.
- `organization_members`: organização, usuário, papel, estado do convite e datas.
- `plans`: catálogo de planos e limites.
- `subscriptions`: organização, provedor de cobrança, identificador externo, plano, status, período e cancelamento.
- `usage_counters` ou eventos de uso: consumo por organização e período.
- `audit_logs`: ator, organização, ação, recurso, data e metadados mínimos.

### Modelo de autorização
- Toda linha de negócio deve pertencer a uma organização por `organization_id`; usuário é membro, não proprietário estrutural dos dados.
- O backend deriva as organizações permitidas da sessão e das associações em `organization_members`; nunca confiar em `organization_id` arbitrário enviado pelo navegador.
- RLS deve validar associação ativa e papel em cada operação, com `USING` e `WITH CHECK` adequados.
- Mensagens WhatsApp, fotos, registros, vendas, gastos, imóveis, leads, configurações e conversas IA precisam compartilhar o mesmo escopo de tenant.
- Webhooks devem resolver o tenant por identificador de integração validado e idempotente; não aceitar tenant definido livremente no payload.
- Funções privilegiadas devem ficar fora de schemas expostos sempre que possível, com grants mínimos e validação explícita de autorização.

### Planos e cobrança
- A assinatura deve pertencer à organização, não a um usuário individual.
- O provedor de pagamento será escolhido antes de implementar cobrança.
- Webhooks de pagamento devem ser autenticados, idempotentes e atualizar o status no backend.
- O frontend apenas exibe o estado; limites e bloqueios precisam ser aplicados no servidor/banco para não depender do JavaScript do navegador.

## 5. Estratégia de migração sem perder dados

1. Inventariar e documentar todas as tabelas, funções, triggers, políticas, buckets, Edge Functions, Secrets (sem expor valores) e fluxos do frontend.
2. Fazer backup lógico completo e cópia de Storage; confirmar disponibilidade de backup gerenciado do Supabase conforme plano.
3. Executar restauração em destino controlado e conferir contagens, chaves, arquivos e relacionamentos. Não chamar um backup de válido antes dessa prova.
4. Criar o tenant inicial correspondente à Carteira JM atual.
5. Associar os registros existentes a esse tenant sem trocar IDs nem apagar dados; mapear explicitamente `user_id` e `owner_user_id`.
6. Migrar gradualmente as políticas RLS para organização/membro, testando cenários de isolamento entre duas organizações e entre papéis diferentes.
7. Atualizar consultas do frontend e Edge Functions para operar com o contexto de organização derivado da sessão.
8. Implementar onboarding, convites e gestão de equipe.
9. Implementar cobrança, planos, limites e webhooks somente após o isolamento estar comprovado.
10. Rodar regressão funcional, segurança e recuperação antes de disponibilizar cadastro público ou vender assinaturas.

## 6. Plano de trabalho proposto

### Fase A — proteção e inventário (agora)
- [ ] Inventariar tabelas, políticas, funções, buckets, triggers, Edge Functions e integrações.
- [ ] Mapear backup de banco e Storage.
- [ ] Criar procedimento de backup/exportação e teste de restauração verificável.
- [ ] Mapear cada fluxo de leitura/escrita para sua tabela e política.

### Fase B — fundação multi-tenant
- [ ] Definir organização, membros, papéis e convites.
- [ ] Definir migração de dados atuais para o tenant inicial.
- [ ] Projetar políticas RLS e testes negativos de isolamento.
- [ ] Migrar fotos, WhatsApp, IA, painel e funções para o contexto de organização.

### Fase C — produto SaaS
- [ ] Onboarding e criação de organização.
- [ ] Planos, limites, cobrança e portal de assinatura.
- [ ] Gestão de equipe e permissões.
- [ ] Configurações e integrações independentes por organização.
- [ ] Auditoria, exportação e exclusão de dados por organização.

### Fase D — lançamento
- [ ] Testes automatizados de isolamento multi-tenant.
- [ ] Testes de carga, limites, erros e webhooks.
- [ ] Política de backup, recuperação e monitoramento.
- [ ] Termos, privacidade, LGPD e suporte operacional.

## 7. Restrições mantidas

- Não criar ambiente de homologação separado nesta etapa.
- Não executar migrações ou alterações destrutivas no banco atual sem backup restaurável e autorização.
- Não publicar mudanças na branch `main` sem aprovação explícita.
- Não inserir registros de teste na base real sem estratégia segura e autorização.
- Não declarar testes de navegador, WhatsApp ou restauração como concluídos sem executá-los.
- Preservar os módulos e os dados existentes; não fazer uma reescrita que descarte funcionalidades.

## 8. Próximo passo técnico

Concluir o inventário de backup e recuperação: identificar opções reais de backup gerenciado disponíveis no projeto/plano, mapear Storage e dados externos omitidos pelo JSON atual e escrever um procedimento de restauração com conferências de integridade. Só depois disso iniciar o desenho de migração multi-tenant.
