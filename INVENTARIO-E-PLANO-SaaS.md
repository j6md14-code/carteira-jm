# Inventário técnico e plano de execução — Carteira JM SaaS

**Data da auditoria:** 17/12/2026  
**Repositório:** `j6md14-code/carteira-jm`  
**Branch de trabalho:** `reestruturacao/auditoria-inicial`  
**Banco atual:** projeto Supabase em uso pela Carteira JM  
**Tipo de atividade realizada:** inspeção de código, metadados, políticas, funções e verificações da plataforma. Sem mutações no banco ou deploy.

## 1. O que é o projeto hoje

A Carteira JM é uma aplicação web de CRM imobiliário. A interface e grande parte da lógica estão concentradas em `index.html`. O Supabase fornece autenticação, banco PostgreSQL, armazenamento de fotos, atualizações em tempo real e funções de backend. O navegador mantém uma cópia local de parte dos dados para acelerar a interface e permitir manter uma última cópia quando há falha de conexão.

A estrutura atual foi criada para uma carteira principal compartilhada com equipe. Para vender como assinatura, o modelo precisa passar a ser multi-tenant: cada cliente (corretor individual ou imobiliária) terá uma organização, e cada usuário será membro de uma ou mais organizações.

## 2. Inventário observado

### Projeto e região
- O projeto está ativo e saudável, usando PostgreSQL 17, na região `us-west-2` (Oregon, Estados Unidos).
- Isso deve entrar na análise de latência para usuários no Brasil e na avaliação de transferência internacional de dados pessoais/LGPD. Não é recomendável migrar de região sem estudar impacto, backups, integrações e custos.
- A ferramenta de inspeção não expôs o plano comercial contratado nem a configuração de retenção de backups; portanto, não foi possível afirmar se o projeto tem backup diário baixável ou PITR habilitado.

### Tabelas de negócio no schema public
- `registros`: dados do CRM organizados pelo campo `colecao`, com `user_id` e identificador do registro. As coleções incluem leads, imóveis, gastos, vendas e configurações.
- `equipe`: relacionamento entre usuário proprietário e membro.
- `imovel_fotos`: metadados das fotos de imóveis; usa `owner_user_id`.
- `whatsapp_conversations` e `whatsapp_messages`: conversas e mensagens; usam `owner_user_id`.
- `nexo_ai_conversations` e `nexo_ai_messages`: histórico de conversas da IA, vinculado a usuário.
- `painel`: armazenamento legado/separado, sem coluna de proprietário ou organização; as políticas usam e-mails fixos.
- `finance_hub_members` e `finance_hub_state`: tabelas de outro módulo financeiro compartilhado no mesmo projeto. Não devem ser alteradas na reestruturação do CRM sem confirmar dependências.

### Storage
- Bucket `property-photos`: público, limite atual de 5 MB e tipos JPG/PNG/WEBP.
- A tabela `imovel_fotos` armazena metadados, mas o backup JSON do CRM não copia os objetos do Storage.
- Para SaaS, fotos devem ter caminho com organização, política de acesso coerente e estratégia de exportação/exclusão por tenant. Tornar o bucket privado exige adaptar os links de imagem e validar os fluxos antes.

### Edge Functions
Foram identificadas funções ativas relacionadas ao CRM e integrações: `crm-chat`, `crm-creative`, `meta-sync`, `painel-sync`, `zapclaw-send`, `zapclaw-webhook`. Também existem funções de Nexo/IA e notificações no mesmo projeto. Cada uma deve ser classificada por produto antes de alterar.

Observações:
- `crm-chat` e `crm-creative` validam o token de usuário antes de executar.
- `zapclaw-send` exige sessão e valida o usuário para o envio manual.
- `zapclaw-webhook` não exige JWT (correto para webhook externo), mas valida assinatura HMAC.
- `meta-sync` usa variáveis fixas de configuração, incluindo `CRM_USER_ID`, e não está pronto para múltiplos clientes independentes.
- `painel-sync` também precisa ser revisado para que o escopo de cada cliente seja derivado de credenciais e vínculo confiáveis, não de valores globais.
- A função `nexo-ai-chat` acessa dados financeiros de outro módulo e deve permanecer fora do escopo da migração do CRM até classificação e autorização específicas.

## 3. Achados de segurança e desempenho do Supabase

A verificação de plataforma retornou os seguintes avisos:

1. Duas funções `SECURITY DEFINER` de Finance Hub são executáveis por `anon` e `authenticated`. As funções são `finance_hub_can_access` e `finance_hub_is_admin`. Como pertencem a outro módulo e são chamadas pelas políticas/Edge Function desse módulo, não foram revogadas. Exigem revisão de escopo e permissões com o responsável pelo Finance Hub.
2. A função `pode_acessar(uuid)` também é `SECURITY DEFINER`, executável por usuário autenticado. Ela é usada pelas políticas RLS de `registros`; sua execução é necessária ao modelo atual. Antes de qualquer mudança, testar comportamento e fixar privilégios mínimos.
3. A proteção contra senhas vazadas está desativada. Recomenda-se avaliar habilitação no Supabase Auth antes de abrir cadastro público.
4. O linter indica chamadas de autenticação reavaliadas por linha nas políticas de `painel` e Finance Hub. É uma otimização, não evidência de falha de autorização.
5. A extensão `pg_net` está no schema `public`; não mover sem analisar dependências.
6. Há duas chaves estrangeiras sem índice de cobertura: `equipe.membro` e `finance_hub_state.updated_by`. A primeira pode ser relevante quando a equipe crescer; a segunda pertence ao Finance Hub.
7. Três índices de WhatsApp aparecem como não utilizados no período/estatística observada. Não remover sem medir consultas e reiniciar estatísticas de uso quando aplicável.

Não foi executada nenhuma alteração para “limpar avisos”. Avisos de outros módulos não devem ser tratados como defeitos do CRM sem análise.

## 4. Achados de arquitetura multi-tenant

- A autorização central atual é baseada em usuário proprietário e equipe (`pode_acessar(user_id)`).
- Fotos e WhatsApp usam `owner_user_id` e consulta à tabela `equipe`.
- IA usa `user_id` diretamente.
- O `painel` usa e-mails hardcoded nas políticas RLS e não tem escopo de tenant.
- `meta-sync` possui um `CRM_USER_ID` configurado globalmente.
- O modelo não contempla organizações, membros com papéis, convites, planos, assinaturas ou limites de uso.
- O localStorage inclui cópias de dados e associações locais de usuário/dono. Com múltiplos clientes, o cache deve ser particionado por usuário e organização e invalidado na troca de contexto.

**Risco principal:** adicionar uma coluna `organization_id` apenas em `registros` não resolve o isolamento. Todas as tabelas, arquivos, funções, webhooks, consultas, caches e políticas precisam aplicar a mesma fronteira.

## 5. Backup: limitações comprovadas no código

O botão atual gera um JSON versão 2 com leads, imóveis, gastos, vendas, configurações e scripts. Não inclui:
- objetos de fotos no Storage;
- conversas e mensagens de WhatsApp;
- histórico de conversas da IA;
- configurações e segredos de integrações que vivem em Secrets;
- estrutura do banco, políticas, funções e configurações de Auth.

A restauração:
- faz upsert em lotes de 200;
- associa o conteúdo ao proprietário atual;
- não remove linhas que não aparecem no arquivo;
- não é transacional como conjunto;
- pode parar no meio e deixar uma restauração parcial.

Logo, é uma ferramenta de importação/mesclagem de dados principais, não um backup integral e nem uma restauração exata. A data registrada na tela não comprova que o arquivo foi guardado ou restaurado com sucesso.

**Limitação operacional desta sessão:** as ferramentas conectadas permitem inspecionar banco, funções, metadados e código, mas não disponibilizam uma operação de exportação/restore integral do PostgreSQL + Storage. Não foi possível produzir nem testar um dump restaurável por esta interface. Antes de migrar, será necessário gerar o backup pelo mecanismo suportado do Supabase (backup gerenciado/PITR conforme plano, e exportação de Storage) e fazer prova de restauração em destino controlado. Isso não significa manter um ambiente de homologação permanente. É uma cópia temporária para validar a recuperação, separada da base atual e removível após a conferência.

## 6. Arquitetura-alvo proposta

### Modelo de dados
- `organizations`: organização/tenant, nome, slug, proprietário, estado e datas.
- `organization_members`: organização, usuário, papel, estado do convite e datas.
- `plans`: catálogo de planos e limites.
- `subscriptions`: organização, provedor, identificador externo, plano, status, ciclo, datas e cancelamento.
- `usage_events` ou contadores por período: uso de IA, WhatsApp, armazenamento e outros itens cobrados/limitados.
- `audit_logs`: ator, organização, ação, recurso e data, sem armazenar segredos ou conteúdo desnecessário.

### Papéis iniciais
- `owner`: titular da organização e responsável pela assinatura.
- `admin`: configura organização, equipe e integrações.
- `manager`: administra carteira e equipe conforme permissões.
- `agent`: trabalha os registros autorizados.
- `viewer`: somente leitura quando aplicável.

Os papéis definitivos e se uma organização pode ter várias equipes devem ser confirmados no desenho funcional.

### Regra de segurança
O backend identifica o usuário pela sessão e resolve a organização pelas associações ativas. Não confiar em um `organization_id` enviado pelo navegador sem validar membership. Toda política RLS deve restringir leitura e escrita pela organização e pelo papel. As funções privilegiadas devem validar o ator e o tenant em cada chamada.

### Integrações
Tokens Meta, WhatsApp, IA e demais credenciais devem ser vinculados à organização e guardados em Secrets/armazenamento seguro do backend. Webhooks precisam identificar a integração/tenant por uma chave verificada e impedir que o payload escolha livremente a organização. A sincronização Meta atual com `CRM_USER_ID` fixo precisa ser redesenhada.

## 7. Sequência de execução obrigatória

### Etapa 0 — proteção
1. Inventariar banco, Storage, Auth, Edge Functions, secrets por nome (sem ler valores), políticas, triggers e integrações.
2. Gerar backup nativo do banco e cópia de objetos Storage.
3. Testar restauração em destino temporário e conferir contagens, chaves, relacionamentos e amostras não sensíveis.
4. Criar plano de reversão e janela de migração.

### Etapa 1 — desenho do tenant
1. Confirmar se o produto vende para corretor individual, equipe ou imobiliária.
2. Definir hierarquia organização → equipe → membro.
3. Definir papéis, convites, troca de organização e transferência de titularidade.
4. Definir o provedor de cobrança e regras comerciais antes de construir assinaturas.

### Etapa 2 — migração compatível
1. Criar tabelas de organizações e membros.
2. Criar uma organização inicial para a Carteira JM atual.
3. Associar registros existentes sem trocar IDs nem apagar linhas.
4. Mapear `user_id` e `owner_user_id` para organização, mantendo compatibilidade temporária.
5. Migrar fotos, WhatsApp, IA e painel após definir a origem e destino de cada registro.

### Etapa 3 — isolamento
1. Criar políticas RLS por organização e papel.
2. Testar duas organizações independentes, inclusive acesso cruzado negado.
3. Testar usuário removido, convite pendente, membro e administrador.
4. Revisar RPCs e funções SECURITY DEFINER.
5. Adaptar Edge Functions, webhooks, Storage e Realtime.

### Etapa 4 — produto por assinatura
1. Cadastro e onboarding.
2. Criação/gestão da organização e convites.
3. Planos e limites no backend.
4. Integração com cobrança, webhooks idempotentes e estados de assinatura.
5. Portal do assinante, cancelamento, inadimplência e exportação/exclusão de dados.

### Etapa 5 — qualidade e lançamento
1. Testes de regressão de todos os módulos atuais.
2. Testes automatizados de isolamento multi-tenant.
3. Testes de falhas de integração e webhooks duplicados.
4. Testes de carga, custos e limites.
5. Backup e recuperação ensaiados, monitoramento, suporte e documentação.
6. Revisão de LGPD, termos, privacidade, retenção e direitos do titular.

## 8. Referências oficiais consultadas
- Supabase — Database Backups: https://supabase.com/docs/guides/platform/backups
- Supabase — Restore to a new project: https://supabase.com/docs/guides/platform/clone-project
- Supabase — Storage: https://supabase.com/docs/guides/storage

As orientações oficiais confirmam que backups do banco não incluem os objetos do Storage. A clonagem/restauração para novo projeto também exige reconfiguração manual de Storage, Edge Functions, Auth, Realtime, extensões e configurações.

## 9. O que foi efetivamente alterado até agora

Na branch de trabalho, não na `main`:
- `supabase-setup.sql`: corrigida a lista de coleções permitidas para contemplar vendas e incluída validação de coleções inesperadas antes de recriar a constraint.
- `AUDITORIA-TECNICA.md`: relatório da auditoria técnica inicial.
- `SAAS-PRONTIDAO.md`: avaliação inicial de prontidão SaaS.
- Este arquivo: inventário aprofundado, achados do linter, limitações de backup e plano de execução.

Nenhuma alteração foi aplicada ao banco de produção, nenhuma Edge Function foi publicada e nenhum dado foi criado, atualizado ou removido durante esta etapa.

## 10. O que ainda não pode ser considerado concluído

- Backup integral e restauração comprovada.
- Migração multi-tenant.
- Testes reais no navegador e em dispositivos.
- Teste real de WhatsApp, Meta, IA, upload e sincronização.
- Cadastro público, planos, cobrança e limites.
- Auditoria jurídica/operacional de LGPD e termos.
- Revisão de segurança independente antes da abertura comercial.

## 11. Critério de conclusão

A Carteira JM só deverá ser considerada pronta para vender quando dois tenants de teste comprovarem isolamento total, incluindo dados, arquivos, mensagens, integrações e IA; quando todos os módulos existentes passarem por regressão; quando backup e restauração forem comprovados; e quando cobrança e limites forem aplicados no backend.

**Não publicar na `main` nem abrir cadastro público antes desses critérios.**
