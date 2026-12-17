# Carteira JM — Sistema de Identidade Visual
**Etapa 2 — proposta-base | 17/12/2026**

## 1. Direção visual

A Carteira JM adotará uma identidade escura, minimalista e funcional: preto/carvão como estrutura, verde como cor de ação e assinatura da marca, tipografia sem serifa e componentes com hierarquia clara. A referência é a simplicidade de interfaces Apple e a leitura objetiva de dashboards financeiros, sem copiar elementos proprietários.

Princípios:
- Contraste e legibilidade antes de decoração.
- Verde reservado a ações primárias, seleção ativa e indicadores positivos; não pintar toda a interface de verde.
- Superfícies neutras em diferentes níveis de elevação, sem cartões com gradientes decorativos.
- Uma linguagem consistente entre todos os módulos.
- Densidade informacional adequada a um CRM: mostrar informação útil sem excesso de caixas e bordas.
- Desktop aproveita espaço horizontal; celular reorganiza conteúdo em fluxo vertical e ações acessíveis ao polegar.
- Estados semânticos (sucesso, alerta, erro, temperatura do lead) não podem depender apenas da cor.

## 2. Paleta proposta

| Token | Cor | Uso |
|---|---|---|
| `--bg` | `#090B0A` | Fundo principal quase preto |
| `--surface` | `#111613` | Superfície de cartões e painéis |
| `--surface-2` | `#171F1A` | Campos, menus e áreas internas |
| `--surface-3` | `#202A23` | Hover, seleção neutra e elevação |
| `--ink` | `#F2F6F3` | Texto principal |
| `--muted` | `#A5B0A8` | Texto secundário |
| `--line` | `#2A352E` | Bordas e divisórias |
| `--accent` | `#20D98A` | Verde de marca, foco e ação |
| `--accent-hover` | `#16BD75` | Hover de ação primária |
| `--accent-pressed` | `#10965C` | Estado pressionado |
| `--accent-soft` | `#10291E` | Fundo sutil de seleção/realce |
| `--accent-ink` | `#06130C` | Texto/ícone sobre botão verde |
| `--success` | `#35C985` | Confirmações e estados concluídos |
| `--warning` | `#F0B64A` | Atenção e pendências |
| `--danger` | `#F06B6B` | Erros, atrasos críticos e exclusão |
| `--info` | `#70A9F5` | Informação e estados neutros |
| `--purple` | `#B49AF2` | IA, apenas quando semanticamente útil |

O verde de marca deve ser vivo e claramente distinto dos fundos. Não usar verde-escuro e verde-claro como duas cores decorativas equivalentes. Os estados semânticos continuam diferenciados para não confundir “ação de marca” com “resultado positivo”.

## 3. Tipografia

- Família principal: Manrope, já carregada no projeto, com fallback para system-ui / SF Pro / Segoe UI.
- Remover a dependência de Fraunces como fonte padrão de títulos de interface; adotar títulos sans-serif para uma linguagem mais coesa e contemporânea.
- Títulos de página: 28–32 px desktop; 24–28 px mobile; peso 700–800.
- Títulos de seção: 18–20 px; peso 700.
- Texto de leitura: 14–16 px; peso 400–500.
- Rótulos e metadados: 11–12 px, peso 600–700; evitar excesso de caixa alta e tracking exagerado.
- Números financeiros e indicadores: alinhamento tabular (`font-variant-numeric: tabular-nums`).
- Não reduzir texto essencial para caber em cartões; permitir quebra responsiva.

## 4. Geometria, espaçamento e elevação

- Escala de espaçamento baseada em múltiplos de 4 px: 4, 8, 12, 16, 20, 24, 32 e 40.
- Raio padrão de cartões: 14–16 px; campos e botões: 10–12 px; chips: totalmente arredondados.
- Bordas finas e discretas; não aplicar borda forte em todos os elementos internos.
- Sombras muito suaves, usadas para separar camadas flutuantes, não para cada cartão.
- Cards com padding padrão de 16–20 px desktop e 14–16 px mobile.
- Separar seções por espaço e hierarquia tipográfica, não por caixas aninhadas sucessivas.

## 5. Botões e controles

- Primário: preenchimento verde vivo, texto quase preto, altura mínima 42 px desktop e 44 px mobile.
- Secundário: superfície neutra, borda discreta e texto principal.
- Terciário/ghost: sem preenchimento, usado para ações auxiliares.
- Destrutivo: vermelho, sempre com confirmação contextual quando irreversível.
- WhatsApp: manter identificação própria e acessível, sem confundir com a cor de ação geral.
- Campos: fundo de superfície, borda neutra, foco com contorno verde visível; rótulos persistentes.
- Estados hover, focus-visible, pressed, disabled e loading devem ser definidos para todos os controles.
- Ações apenas com ícone devem ter rótulo acessível e área clicável adequada.

## 6. Cartões, tabelas e indicadores

- KPI: número em destaque, rótulo curto, contexto/período e variação quando existir base comparável.
- Não usar apenas uma faixa colorida no topo para distinguir cada KPI.
- Tabelas: cabeçalho discreto, linhas legíveis, alinhamento numérico à direita e rolagem horizontal controlada no celular.
- Gráficos: fundo neutro, grade mínima, legenda e período explícitos; cores consistentes com a semântica.
- Funil: etapas com nomes e contagens visíveis; não comunicar status somente por matiz.
- Cards de lead: nome, etapa, temperatura, última interação e próxima ação devem ter prioridade sobre pontuação e atalhos secundários.

## 7. Ícones

- Adotar uma única família de ícones outline, com espessura consistente (aprox. 1.8–2 px), tamanho padrão 18–20 px.
- Ícones de navegação e ações devem seguir a mesma linguagem; evitar misturar emoji, ícones preenchidos e outline aleatoriamente.
- Reutilizar os SVGs existentes quando atenderem ao padrão; substituir gradualmente os inconsistentes. Não introduzir biblioteca paga nem dependência externa nova.
- Sempre acompanhar ícones pouco óbvios com texto ou tooltip; nunca depender só do desenho.

## 8. Navegação

- Desktop: sidebar estável, grupos curtos, item ativo com fundo verde suave e indicador claro; verde vivo apenas no detalhe de seleção, não em grandes blocos luminosos.
- Barra superior: busca global, notificações e perfil, sem competir com o título e o conteúdo da página.
- Mobile: navegação inferior limitada às ações principais, botão “Mais” para módulos secundários e drawer organizado; respeitar safe areas e teclado virtual.
- Estados ativo, foco e seleção devem ser perceptíveis em alto contraste.
- Não alterar IDs, listeners ou estrutura de navegação nesta etapa; a implementação ocorrerá em momento controlado.

## 9. Responsividade

- Desktop amplo: conteúdo em grid com largura útil, sem esticar linhas de leitura excessivamente.
- Tablet: reduzir colunas progressivamente e permitir que painéis secundários desçam de posição.
- Mobile: uma coluna como padrão; cards podem usar duas colunas apenas para métricas compactas quando houver largura suficiente.
- Formulários: campos em coluna, botões com área de toque confortável; modais tornam-se folhas/telas quase integrais quando necessário.
- Tabelas: oferecer resumo em cards ou rolagem horizontal com indicação, sem esconder dados essenciais.
- Testar pelo menos 360, 390, 430, 768, 1024, 1366 e 1440 px; também orientação e teclado virtual.

## 10. Acessibilidade e estados

- Contraste de texto conforme WCAG AA sempre que possível (4.5:1 para texto normal; 3:1 para texto grande e componentes).
- Foco de teclado visível e ordem de tabulação lógica.
- Estados de carregamento, vazio, erro, offline e sincronização com texto explícito.
- Cor acompanhada de ícone, texto ou padrão visual.
- Movimento reduzido respeitado via `prefers-reduced-motion`; transições curtas e não essenciais.

## 11. Aplicação por módulo

- Dashboard: prioridade visual para tarefas e indicadores acionáveis, não decoração.
- Leads/Clientes: hierarquia de relacionamento, etapa, última interação e próxima ação.
- Conversas IA/WhatsApp: leitura confortável de mensagens, estados de atendimento e contexto sem ruído.
- Imóveis: fotografia e preço em destaque, metadados compactos, galeria consistente.
- Vendas/Gastos/Campanhas/Relatórios: números tabulares, período e fórmulas transparentes.
- Agenda: datas, atrasos e próximos compromissos evidentes.
- Estúdio IA: prévia do material como foco, controles agrupados e consumo de API informado.
- Configurações: formulários agrupados por assunto, explicações claras e ações destrutivas separadas.

## 12. Compatibilidade com o projeto existente

A auditoria encontrou CSS com variáveis de tema misturadas a cores fixas claras/azuis em componentes antigos, além de cabeçalho com fundo branco e estilos semânticos conflitantes com o tema escuro. A implementação deverá:
1. centralizar cores em tokens CSS;
2. substituir hardcodes incompatíveis por tokens semânticos;
3. revisar contraste de todos os componentes e estados;
4. preservar IDs, funções, eventos, integrações e persistência;
5. evitar uma substituição global cega de cores, pois cores de status têm significado próprio;
6. implementar em branch isolada, sem tocar em main, banco, Edge Functions ou deploy.

## 13. Critérios de aceite da Etapa 2

- Paleta preto + verde aprovada e contrastada.
- Tipografia, escalas, raios, sombras, botões, campos, cartões, tabelas, gráficos, ícones e navegação documentados.
- Diretrizes desktop/mobile definidas.
- Cores semânticas acessíveis e consistentes.
- Inventário dos estilos legados que precisam ser convertidos.
- Nenhuma alteração funcional ou de produção feita nesta etapa de definição.

## 14. Restrições operacionais

Orçamento adicional R$ 0,00. Não adicionar serviços, fontes pagas, bibliotecas pagas, projetos, upgrades ou assinaturas. Não alterar dados, schema, policies, Storage, Edge Functions, secrets, main ou produção. O consumo da API de IA não é necessário para esta etapa.
