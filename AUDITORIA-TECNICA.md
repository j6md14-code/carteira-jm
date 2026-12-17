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

## 11. Auditoria visual das 14 capturas recebidas — concluída

**Material:** 14 capturas fornecidas pelo usuário em duas remessas (10 + 4). Duas capturas mostram rolagem complementar do Dashboard e duas mostram partes do Estúdio IA; não são telas independentes.

### 11.1 Cobertura visual efetivamente recebida

- Dashboard: 2 capturas (visão superior e continuação inferior).
- Leads: 1.
- Clientes: 1.
- Conversas com IA: 1.
- WhatsApp: 1.
- Scripts: 1.
- Imóveis: 1.
- Vendas: 1.
- Campanhas e gastos: 1.
- Estúdio IA: 2 (parte superior e configurações inferiores).
- Agenda: 1.
- Relatórios: 1.

Total: 14 capturas. A tela Configurações não foi incluída nas imagens; sua estrutura foi mapeada pelo código, mas sua avaliação visual permanece pendente. Não se deve declarar que as 14 capturas cobrem 14 módulos distintos.

### 11.2 Achados por área

**Dashboard**
- A primeira dobra concentra saudação, filtros de período e quatro indicadores, mas o painel lateral do Estúdio IA compete por espaço com a visão comercial.
- O funil e o gráfico de evolução têm espaço relevante, porém a leitura do funil depende de rótulos/contagens e o gráfico precisa deixar explícitos período e origem dos dados.
- A continuação inferior apresenta agenda, imóveis em destaque e indicadores de meta, vendas, comissão e custo por lead. Esses blocos são úteis, mas aparecem como painéis paralelos; a futura reorganização deve priorizar ações pendentes e permitir chegar ao lead, imóvel ou campanha que originou cada indicador.
- O estado “nenhum compromisso” é claro, mas precisa orientar para próximos retornos, não apenas oferecer botão genérico.

**Leads**
- Os filtros de temperatura, etapa, imóvel e ordenação são úteis.
- Os cartões exibem temperatura, etapa, pontuação e atalhos de WhatsApp, script e abertura. Há risco de excesso de controles repetidos e baixa visibilidade da próxima ação/data de retorno.
- A captura mostra 11 leads na coluna “Novo”, número que representa apenas o estado visual daquele momento, não regra fixa.
- O redesenho deve priorizar responsável, último contato, próxima ação, prazo e vínculo com imóvel/campanha sem perder ações rápidas.

**Clientes**
- A tela explica que clientes são compradores com venda registrada ou leads convertidos e informa que cada pessoa aparece uma única vez.
- O estado vazio e os indicadores são simples, mas o botão “Novo cliente” merece revisão arquitetural: a persistência principal não possui coleção independente de clientes; a experiência precisa evitar criar segundo cadastro desconectado do lead original.
- A relação lead convertido → cliente → venda deve ser rastreável e sem duplicidade.

**Conversas com IA**
- A tela separa painel de seleção/atendimento e histórico da conversa, com instruções de uso.
- O estado vazio ocupa grande área sem oferecer fila clara de leads que precisam de resposta.
- A IA sugere respostas para envio manual; essa distinção deve continuar explícita. A experiência deve apresentar contexto do lead, imóvel, mensagens e notas sem prometer envio automático.

**WhatsApp**
- A interface em duas colunas facilita alternar conversas e acompanhar mensagens.
- A captura mostra estados como “Aguardando corretor”, controles de retomar qualificação e pausar IA. Esses estados são críticos e devem ter nomenclatura e comportamento inequívocos.
- Precisam ganhar prioridade: fila por urgência, mensagens não respondidas, transferência para atendimento humano, estado da IA e vínculo confiável com lead/imóvel.
- A integração depende de tabelas e funções próprias; não pode ser tratada como mero componente visual do módulo Leads.

**Scripts**
- Categorias e contagem de scripts ajudam a localizar mensagens por etapa comercial.
- Cartões com texto longo e botões Copiar/Editar podem ficar extensos; considerar busca, favoritos e associação contextual ao estágio do lead.
- Variáveis como nome, imóvel, bairro, valor, visita e corretor devem ser validadas para evitar envio de texto com campos não preenchidos.

**Imóveis**
- Os cartões exibem status, código, preço, fotos, tipo/localização, investimento, leads e vendas.
- A captura mostra cartões sem fotos cadastradas e outros com galeria. O estado sem foto deve ser distinguível sem dominar o cartão.
- Indicadores de investimento/leads/vendas precisam abrir a origem detalhada e usar o mesmo critério temporal das campanhas e relatórios.
- A integridade da galeria depende da tabela imovel_fotos e do bucket property-photos, não apenas do registro do imóvel.

**Vendas**
- Os indicadores de total vendido, comissão dos corretores e valores a receber são úteis, assim como a divisão de valores por corretor.
- A tela está vazia na captura; não foi possível validar visualmente uma venda preenchida, edição, cancelamento ou recebimento parcial.
- A regra de comissão exibida na interface precisa ser confirmada no código e tratada como configuração/regra de negócio, não inferida a partir da imagem.
- A futura tela deve distinguir valor bruto, comissão prevista, comissão recebida, saldo a receber e situação do negócio.

**Campanhas e gastos**
- A captura mostra filtro temporal, estado de anúncios, sincronização Meta, tabela de gastos/leads/custo por lead e comparação de campanhas.
- Campanhas e despesas manuais são conceitos diferentes, ainda que compartilhem hoje a view e parte da estrutura. A nova arquitetura deve oferecer áreas e filtros claros, preservando vínculo campanha → imóvel → leads → gastos → vendas.
- A sincronização Meta precisa mostrar data/hora da última atualização e diferenciar dado importado de lançamento manual.
- Métricas de custo por lead precisam explicitar numerador, denominador e período para evitar divergência com Dashboard/Relatórios.

**Estúdio IA**
- A tela reúne conversa, contexto do anúncio, seleção de imóvel, layout padrão e atalhos para formato/qualidade.
- A parte inferior explica a direção criativa para fotos e textos, além do consumo de créditos da API. Essa informação de custo por uso deve permanecer transparente.
- A escolha de proporção e qualidade precisa estar conectada ao resultado solicitado e não escondida em configurações distantes.
- O layout padrão é salvo no navegador conforme a interface informa; pode não acompanhar o usuário em outro dispositivo. A decisão sobre persistência em nuvem deve ser tomada depois de avaliar custo e fluxo atual.
- A área vazia de conversa/resultado ocupa grande espaço; a futura composição deve valorizar a prévia gerada e o histórico sem apagar o contexto do imóvel.

**Agenda**
- A tela informa que visitas e retornos são organizados a partir de compromissos registrados nos leads.
- Indicadores de compromissos, visitas e follow-ups e filtros Hoje/Próximos 7 dias/Todos são uma boa base.
- Como os compromissos são derivados dos leads, a edição e conclusão precisam atualizar o lead de origem e vice-versa. A agenda deve destacar atrasados e próximos retornos.

**Relatórios**
- A tela consolida aquisição, funil comercial e resultado financeiro.
- Os indicadores de leads cadastrados, em atendimento e conversão são úteis, mas a captura apresenta 23 leads e 23 em atendimento; isso merece validação da definição de cada estágio para não sugerir conversão inexistente.
- Funil e origem dos leads precisam permitir detalhamento até o registro/campanha de origem.
- Indicadores financeiros (VGV, comissão, imóveis) aparecem abaixo da dobra; hierarquia e filtros devem permitir compreender período e critérios sem misturar estoque, vendas concluídas e valores previstos.

### 11.3 Diagnóstico visual transversal

1. O tema escuro com acentos dourados está aplicado de modo consistente na interface capturada; a próxima identidade visual deve partir de requisitos explícitos do usuário (preto e verde, contraste real e não apenas variações de verde), sem presumir que a paleta atual é a desejada.
2. Há repetição de cartões, bordas, botões de ação e indicadores. A padronização de componentes deve reduzir variações, não apenas trocar cores.
3. O espaço acima da dobra é disputado por cartões e painéis laterais. Em desktop, priorizar hierarquia e densidade; em celular, reorganizar conteúdo e ações sem simplesmente comprimir colunas.
4. Estados vazios são frequentes nas capturas de Clientes, Conversas IA, Agenda e Vendas. Devem explicar o que falta, oferecer ação contextual e preservar a orientação do usuário.
5. Indicadores se repetem entre Dashboard, Vendas, Campanhas e Relatórios. Precisam compartilhar fórmulas e critérios de período para não exibir números contraditórios.
6. Ações críticas devem ter feedback de sucesso/erro e estado de sincronização; o rótulo “Sincronizado” não deve mascarar dados locais ou falha posterior.
7. A barra lateral mostra grupos de navegação, mas a navegação longa exige rolagem. A futura arquitetura deve preservar acesso rápido aos módulos usados com frequência e manter o restante organizado.
8. A análise das capturas é de desktop. A responsividade móvel continua dependente de inspeção/teste em viewport real; não se declara validada apenas pelo código.

## 12. Arquitetura recomendada para a próxima etapa

### 12.1 Fonte de verdade e relações

- Leads permanece a entidade central de relacionamento e qualificação.
- Clientes deve ser uma visão consolidada/estado derivado de leads convertidos e vendas, até que uma necessidade concreta justifique entidade própria.
- Imóveis permanece entidade própria; fotos ficam em galeria auxiliar vinculada ao imóvel.
- Vendas registra negócios concluídos e deve apontar para cliente/lead e imóvel, sem duplicar dados de contato.
- Agenda organiza compromissos e retornos vinculados ao lead de origem.
- WhatsApp conserva mensagens e estados próprios, com associação ao lead quando identificável.
- Conversas IA usa o contexto comercial e o histórico, sem substituir o histórico original de WhatsApp.
- Scripts são conteúdo reutilizável associado a etapas e contextos comerciais.
- Campanhas registra desempenho/origem de aquisição; Gastos registra despesas. A ligação entre eles permite calcular custo por lead sem confundir importação Meta e lançamentos manuais.
- Estúdio IA é ferramenta de produção; deve usar dados do imóvel como contexto, mas não alterar o cadastro imobiliário sem ação explícita.
- Dashboard e Relatórios são camadas de leitura derivadas das mesmas fontes, com fórmulas compartilhadas.

### 12.2 Ordem de prioridade recomendada

**P0 — preservar operação e integridade**
- Não alterar banco/Storage/Edge Functions sem cópia recuperável e teste.
- Corrigir divergências entre métricas e estados de sincronização.
- Garantir que cada ação comercial mantenha vínculo e histórico.
- Revisar permissões privilegiadas e autenticação sem interromper os módulos Finance Hub/NEXO.

**P1 — melhorar fluxo comercial**
- Fila de atendimento com próximos passos, retornos atrasados e leads quentes sem retorno.
- Detalhe do lead como ponto de ligação entre cadastro, imóvel, mensagens, scripts, agenda e histórico.
- Clientes e vendas sem duplicação de contatos.
- Agenda conectada às ações pendentes dos leads.

**P2 — organizar análise e produtividade**
- Separar a experiência de Campanhas e Gastos mantendo métricas e origem compartilhadas.
- Padronizar métricas e filtros de período.
- Melhorar navegação, estados vazios, busca, filtros e atalhos.
- Estúdio IA com contexto, configurações e prévias mais claros.

**P3 — refatoração técnica gradual**
- Desacoplar o monólito por módulos/recursos somente depois de mapear contratos, IDs, eventos e dependências.
- Manter o index.html original funcional durante a transição.
- Executar regressão por módulo e em desktop/mobile antes de qualquer publicação.

### 12.3 Escopo atual confirmado pelo usuário

O CRM será usado pelo próprio usuário nesta fase. Não faz parte do escopo atual implementar SaaS multiempresa, cadastro de imobiliárias, planos, assinaturas, cobrança, onboarding de clientes ou isolamento multi-tenant comercial. Documentos anteriores que tratam de prontidão SaaS são apenas avaliação técnica histórica, não autorização para construir essas funções agora.

### 12.4 Restrições de custo e segurança

- Orçamento adicional: R$ 0,00. Não criar branches de banco pagas, projetos, upgrades, serviços ou assinaturas.
- A única despesa admitida é o consumo da API de IA já integrada, dentro do uso atual.
- Nenhuma mudança de produção, deploy, merge para main, migração estrutural ou alteração de secrets foi autorizada nesta etapa.
- Não testar restauração/importação sobre dados reais.
- Não remover índices, alterar SECURITY DEFINER, policies, bucket público ou configurações Auth sem análise de dependências, plano de reversão e autorização específica.

## 13. Conclusão da Etapa 1

A auditoria estática do código, a inspeção de metadados/consultas somente leitura do Supabase e a comparação visual das 14 capturas foram concluídas no escopo possível sem custos adicionais e sem alterar produção.

**Conclusões:**
- A interface tem base funcional ampla, mas carece de hierarquia de ações e integração visual entre módulos.
- Leads é o eixo do fluxo comercial; Clientes, Agenda, Conversas, Dashboard e Relatórios dependem dele.
- Campanhas e Gastos precisam de experiências distintas com dados conectados.
- WhatsApp, fotos, IA e sincronização Meta são integrações próprias e exigem testes específicos.
- Backup atual é parcial e não permite prometer restauração integral.
- Existem alertas de segurança e desempenho que devem ser tratados de forma controlada, sem mudanças precipitadas.
- A tela Configurações não foi visualmente capturada; sua análise visual fica registrada como pendência pontual.
- Testes de navegador, responsividade em dispositivos reais, fluxos ponta a ponta, envio real de WhatsApp e restauração integral permanecem não executados.

**Status:** Etapa 1 concluída como auditoria e arquitetura de referência. As limitações e testes pendentes ficam explícitos; isso não significa que a aplicação foi certificada ou que todas as integrações foram testadas. A Etapa 2 poderá começar após a aprovação do usuário, mantendo o escopo pessoal e o orçamento zero.
