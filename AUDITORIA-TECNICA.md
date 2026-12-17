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


## 9. Auditoria estática da interface original — continuação da Etapa 1

**Arquivo analisado:** `index.html`, preservado sem alterações nesta rodada. A leitura do arquivo confirma uma aplicação monolítica: estrutura HTML, estilos, renderização, regras de negócio, eventos e integrações ficam concentrados no mesmo documento.

### 9.1 Navegação e módulos realmente implementados

A navegação inicial contém Dashboard, Leads, Conversas, Scripts, Imóveis, Vendas, Campanhas e gastos e Estúdio IA. Durante a inicialização, o próprio JavaScript acrescenta Clientes, WhatsApp, Agenda e Relatórios. Configurações é acessada por um botão separado. Portanto, a navegação final é montada em mais de um ponto do arquivo, e não em uma única definição central.

As telas identificadas no dispatcher de renderização são:
- Dashboard (`painel`);
- Leads (`leads`);
- Clientes (`clientes`);
- Conversas com IA (`ia_conversas`);
- WhatsApp (`whatsapp`);
- Scripts (`scripts`);
- Imóveis (`imoveis`);
- Vendas (`vendas`);
- Campanhas e gastos (`gastos`);
- Estúdio IA (`ia_estudio`);
- Agenda (`agenda`);
- Relatórios (`relatorios`);
- Configurações (`ajustes`).

A separação entre “Campanhas” e “Gastos” não corresponde a duas telas independentes no dispatcher: ambos aparecem sob a mesma view `gastos`. Essa distinção deverá ser considerada no redesenho, sem duplicar dados ou regras financeiras.

### 9.2 Dependências e compartilhamento de dados entre módulos

- Leads é a principal fonte de dados comerciais. A tela Clientes é derivada dos leads convertidos/marcados como clientes e das vendas; não há, no código examinado, uma coleção independente de clientes na persistência principal.
- Agenda deriva visitas, próximos contatos e compromissos armazenados dentro dos registros de leads. A criação de compromisso exige associá-lo a um lead.
- Relatórios calcula indicadores a partir de leads, vendas e imóveis.
- Conversas com IA usa o cadastro do lead, seu histórico de mensagens/notas e o imóvel associado para compor o contexto enviado à função `crm-chat`.
- Estúdio IA consulta os imóveis e mantém histórico/layout em estado próprio; suas rotinas de persistência precisam ser avaliadas separadamente do CRUD principal.
- WhatsApp usa tabelas próprias (`whatsapp_conversations` e `whatsapp_messages`) e tem renderização/eventos próprios, fora do fluxo principal de coleções em `registros`.
- Fotos dos imóveis usam `imovel_fotos` e o bucket `property-photos`, separados dos dados básicos do imóvel.

Essas dependências mostram que alterações visuais não podem tratar cada tela como um produto isolado. Uma mudança no cadastro de lead pode repercutir em Clientes, Agenda, Conversas IA, WhatsApp, Dashboard e Relatórios.

### 9.3 Persistência, cache e sincronização observados no código

- A aplicação carrega as coleções principais de `registros` filtrando por `user_id = donoId`, paginando a consulta em blocos de até 1.000 linhas.
- O cache local guarda leads, imóveis, gastos, vendas, configurações e scripts no navegador.
- O Realtime acompanha alterações na tabela `registros`; as alterações recebidas atualizam o estado local e provocam nova renderização.
- O contexto de equipe pode trocar `donoId` para o proprietário da equipe. O cache usa chave associada ao usuário/contexto, o que exige testes específicos ao alternar contas e membros.
- WhatsApp, fotos e demais tabelas auxiliares não são cobertos pelo mesmo mecanismo simples de cache das coleções principais.

Ponto de atenção: o carregamento principal chama a busca de dados e a assinatura Realtime após a entrada, e o tratamento de erro de sincronização mantém uma cópia local. A interface precisa distinguir claramente dados sincronizados, dados locais antigos e falha de conexão para evitar que o usuário interprete cache como confirmação de gravação no servidor.

### 9.4 Backup e restauração — confirmação pelo código

O backup baixável inclui leads, imóveis, gastos, vendas, config e scripts. Não inclui, nesse arquivo JSON, fotos/objetos do Storage, conversas e mensagens do WhatsApp, conversas da IA em tabelas auxiliares, autenticação, policies, funções Edge ou configuração do projeto.

A restauração faz upsert em lotes de 200 registros e interrompe o processo quando um lote falha. Não há transação única abrangendo todos os lotes nem exclusão automática de registros ausentes no arquivo. Portanto, trata-se de importação/mesclagem parcial, não de restauração integral e exata do sistema. Não executar restauração experimental sobre dados reais.

### 9.5 Pontos arquiteturais e de manutenção a tratar no redesenho

1. **Arquivo monolítico:** grande concentração de CSS e JavaScript no `index.html` aumenta o risco de regressões e torna difícil localizar a origem de regras visuais conflitantes.
2. **Navegação distribuída:** parte dos botões existe no HTML e parte é injetada pelo JavaScript. A navegação desktop e a navegação móvel precisam ser verificadas como um conjunto.
3. **Estilos acumulados:** há diversos blocos de estilo adicionados ao longo do arquivo, inclusive correções específicas de módulos. Antes de consolidar CSS, mapear precedência e dependências para não remover correções funcionais.
4. **Renderização por substituição do conteúdo:** o dispatcher recria o conteúdo de `#app` e depois registra eventos por seletores `data-*`. Cada módulo redesenhado deve preservar os contratos de eventos ou migrá-los de modo coordenado.
5. **Modelos derivados:** Clientes, Agenda e Relatórios são parcialmente derivados de outras entidades. Não criar coleções duplicadas sem uma decisão explícita de arquitetura e migração.
6. **Integrações desacopladas:** WhatsApp, galeria de fotos, IA e sincronização Meta têm estados e fluxos próprios. Precisam de auditoria individual e testes específicos.
7. **Prévia demonstrativa embutida:** o próprio `index.html` contém lógica de dados demonstrativos ativada por arquivo local ou parâmetro `preview=1`. A exclusão dos dois arquivos de prévia não remove essa lógica interna; ela deve ser avaliada separadamente antes de qualquer limpeza, para não confundir modo demonstrativo com a aplicação original.

### 9.6 Limitação da inspeção visual

A leitura do código permite mapear módulos, componentes, navegação e comportamento previsto, mas não substitui a inspeção visual das 14 capturas de tela solicitadas no escopo. As capturas não estavam disponíveis nos arquivos pesquisáveis desta sessão. Assim, não foram feitas afirmações sobre detalhes visuais que dependam de observação direta das imagens. A comparação visual tela a tela permanece pendente até que os arquivos sejam disponibilizados novamente.

### 9.7 Situação desta continuação

- Os dois arquivos HTML de prévia foram removidos somente da branch de reestruturação.
- O `index.html` original não foi alterado.
- A `main` não foi modificada.
- Nenhuma alteração foi aplicada ao Supabase ou a dados de produção.
- Esta continuação permanece uma análise estática do código; não equivale a teste funcional em navegador.


## 10. Navegação móvel, temas e experiência responsiva

A inspeção adicional do código identificou uma segunda camada de navegação específica para dispositivos móveis:

- A barra inferior fixa apresenta quatro atalhos principais: Dashboard, Leads, Imóveis e WhatsApp.
- Um botão “Mais” abre um drawer com as demais telas, incluindo Configurações.
- Os botões originais da navegação são reaproveitados; a camada móvel move elementos existentes para uma estrutura própria e mantém seus listeners.
- O estado ativo da barra inferior é sincronizado por observadores de mutação do DOM.
- O layout móvel é ativado por media query de até 760 px ou pelo parâmetro `app=1`.

Implicações para a Etapa 2:
1. O redesenho deve validar a experiência completa dentro do drawer, e não apenas os quatro atalhos da barra inferior.
2. Toda tela precisa permanecer acessível em celular, inclusive Clientes, Conversas IA, Scripts, Vendas, Campanhas/Gastos, Estúdio IA, Agenda, Relatórios e Configurações.
3. A troca de módulo deve preservar os estados de formulários, modais e conversas quando isso for esperado pelo fluxo; a renderização atual substitui o conteúdo de `#app`, então isso exige teste por módulo.
4. A navegação móvel e a desktop são estruturas diferentes sobre os mesmos controles. Uma alteração em IDs, classes ou posição dos botões pode afetar a outra.

O código também mantém a preferência de tema claro/escuro em `localStorage`, com tema escuro como padrão, e guarda separadamente a preferência de recolher/expandir a navegação lateral. Essas preferências são locais ao navegador, não configurações sincronizadas na conta.

**Limite:** a leitura estática confirma a estrutura e as regras responsivas implementadas, mas não comprova o resultado visual em larguras reais, orientação, teclado virtual ou dispositivos físicos. Esses testes continuam pendentes.
