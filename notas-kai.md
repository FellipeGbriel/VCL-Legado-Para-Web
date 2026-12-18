# Notas do Kai: diário da migração

Registro de cada passo da migração feito com o Kai: o prompt usado, a resposta do Kai,
os prints associados e o que foi revisado ou corrigido, e por quê. Este arquivo alimenta
o capítulo "Aprendendo a trabalhar com o Kai".

## Ambiente

| Item | Valor |
|---|---|
| RAD Studio | 13.2 Florence (37.0) |
| Kai | 1.1.2 |
| Agente e modelo usados | Google Antigravity (ACP), modelo Neon (só para registro: o livro não recomenda modelo) |
| Esforço e modo da sessão | High / Default |
| Pasta de trabalho | `vcl-modernizado\` |

> Os resultados variam conforme o modelo. O que importa no livro é o método:
> pedir pouco por vez, exigir que o Kai cite arquivo e linha, e revisar antes de aceitar.

---

## Passo 1: Diagnóstico do sistema legado

**Objetivo:** entender o projeto antes de mudar qualquer coisa. Nenhum arquivo é alterado.

**Prompt:**

```text
Você vai me ajudar a modernizar este projeto VCL antigo (mastapp.dproj, o sample "Marine Adventures" da Embarcadero). Antes de mudar qualquer coisa, quero um diagnóstico. Não altere nenhum arquivo nesta etapa.

Leia os arquivos .pas e .dfm do projeto e responda em português:

1. Quais tecnologias de acesso a dados e quais componentes legados ou descontinuados o projeto usa, e em quais units.
2. Onde estão as regras de negócio (cálculos, validações, numeração de clientes e pedidos, valores padrão). Para cada uma, cite a unit, o componente e o evento.
3. O que está misturado com a interface: regras dentro dos formulários e mensagens ao usuário (ShowMessage, MessageDlg) dentro do DataModule.
4. Bugs ou riscos que você encontrar, com a unit, a linha e o trecho de código.
5. Um plano em passos pequenos para trocar o BDE por FireDAC com um banco SQLite e separar as regras de negócio em units próprias, que depois possam ser usadas também por um servidor web, mudando o mínimo possível nos formulários.

Quando não tiver certeza de algo, diga que não tem certeza em vez de supor.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-01.txt` (748 linhas). A resposta não
cabia num copiar e colar do chat; por isso foi pedido ao Kai, numa segunda mensagem, que
salvasse a resposta num arquivo (`diagnostico.txt`, depois movido para `roteiro\`).

**Como o Kai trabalhou:** listou os arquivos com um comando PowerShell, chamou
`Kai_getProjectInfo` e leu cerca de 33 arquivos com `view_file`. Não alterou nenhum
arquivo do projeto. Ao iniciar a sessão, o Kai criou um `AGENTS.md` na pasta do projeto,
com instruções para o agente usar as ferramentas MCP do Kai (`getEditorLines`,
`applyEdit`, `addFileToProject`, `runProject` etc.) em vez de ler e gravar o disco direto.

**Prints:** `kai-06-prompt-diagnostico.png` (prompt colado, antes de enviar) e
`kai-07-resposta-diagnostico.png` (início da seção 1 da resposta).

**Revisão:** cada afirmação abaixo foi conferida no código.

- **Acertos:** 11 `TTable` e 5 `TQuery`; `Exclusive = True` só em NextCust e NextOrd;
  linhas citadas em Main.pas (172, 209, 210, 256, 271, 308) corretas; regras, validações,
  numeração e valores padrão nos eventos certos do `DataMod`; UI dentro do DataModule
  (`Confirm`/`MessageDlg`, `ShowMessage`, `Screen.Cursor`).
- **Comparação com a lista de bugs levantada antes (6 itens):**

  | Bug levantado antes | O Kai encontrou? |
  |---|---|
  | `PartsQueryCalcFields` usa campos de `Parts` | Sim (BUG 1) |
  | `Format('%d', [PartNo])` com Double | Sim (BUG 2) |
  | `EncodeDate(95,01,01)` | Sim (BUG 6) |
  | RPTSMITH.CON sem try/finally | Sim (RISCO 6) |
  | Tabelas contadoras sem transação | Sim (RISCO 2) |
  | `FindWindow(nil,'InterBase Server')` | Só como recurso legado, não como risco |

- **O Kai foi além e acertou:** `ItemsBeforePost` troca o `ItemNo` também em edição (BUG 3);
  excluir item não estorna `Parts.OnOrder` (BUG 4); `CancelBtnClick` chama
  `OrdersAfterCancel` direto e pula a confirmação (BUG 5); `OrdersTerms` com `Size = 6` e
  a opção 'Prepaid' com 7 letras (BUG 7); grid do `SearchDlg` com colunas de Parts em
  `ShowModalCust`, que não tem chamadores (BUG 11); `ORDER BY ... descending` não roda em
  SQLite (RISCO 1); estado global em `TMastData` incompatível com servidor web (RISCO 10).
- **O Kai corrigiu a minha lista:** eu tinha anotado que o RPTSMITH.CON era gravado na pasta
  atual. O Kai disse que `TIniFile` sem caminho grava na pasta do Windows, e está certo
  (é o comportamento de `WritePrivateProfileString`). Boa lição: revisar vale nos dois sentidos.
- **Ponto discutível:** BUG 8 (`CloseBtn` com `Cancel = True` e `ModalResult = mrOk`) parece
  decisão de projeto do sample (Fechar grava), não necessariamente bug.
- **Risco que não se confirmou:** RISCO 12 (`array[TDataSetState]` com 13 strings). O enum em
  `Data.DB.pas` do 13.2 tem exatamente 13 valores e o projeto compila. O Kai marcou esse
  ponto como incerto, que era o comportamento pedido.
- **Plano (seção 5) maior que o necessário:** propõe camada de serviços, DUnitX,
  `TFDSchemaAdapter` e cita Horse/DataSnap/RAD Server. Para o livro, o plano é reduzido a
  passos pequenos e ao WebBroker, que é a stack escolhida.

**Correções e decisões:**

- A resposta foi aceita como diagnóstico. Nenhum código mudou neste passo.
- Próximo passo: migrar os dados Paradox para SQLite com um utilitário próprio.

---

## Passo 2: Migrar os dados do Paradox para SQLite

**Objetivo:** um utilitário de console (`migrador\`) que lê o Paradox pelo BDE (só `TTable`)
e grava num SQLite novo (`dados\mastapp.db`) com FireDAC. O projeto VCL não muda.

**Estrutura real das tabelas (lida pelo BDE, para conferir o resultado):** CUSTOMER 55,
ORDERS 205, ITEMS 945, PARTS 59, VENDORS 23, EMPLOYEE 42 registros; NEXTCUST, NEXTORD e
NEXTITEM com 1 registro cada. `ORDERS.Terms` é `String(6)` também na tabela, o que confirma
o BUG 7 do diagnóstico.

**Decisões de tipo (tomadas antes do prompt, conferidas em `FireDAC.Phys.SQLite.pas`):**
`INT` vira `TIntegerField` (Int32); `INTEGER PRIMARY KEY` viraria Int64, por isso as chaves
usam `INT`. `CURRENCY` vira `ftCurrency`; `DATETIME` vira `ftDateTime`; `BOOLEAN` vira `ftBoolean`.

**Prompt:**

```text
Agora vamos tirar os dados do Paradox. Crie um utilitário de console que copie os dados das tabelas Paradox do MastApp para um banco SQLite novo. Não altere nada no projeto mastapp.dproj nesta etapa.

Requisitos:

1. Crie o arquivo ..\migrador\Migrador.dpr (pasta irmã de vcl-modernizado), um programa de console ({$APPTYPE CONSOLE}) em um único arquivo, sem formulários.
2. Origem: tabelas Paradox lidas pelo BDE, com TTable e DatabaseName = 'DBDEMOS' (o alias já aponta para a pasta dos dados). Use somente TTable. Neste Windows, qualquer TQuery do BDE (Local SQL) gera access violation em IDAPI32.DLL.
3. Destino: SQLite com FireDAC, no arquivo ..\dados\mastapp.db (relativo à pasta do executável; aceite outro caminho como primeiro parâmetro da linha de comando). Se o arquivo já existir, apague e recrie.
4. Tabelas: CUSTOMER, ORDERS, ITEMS, PARTS, VENDORS, EMPLOYEE, NEXTCUST, NEXTORD e NEXTITEM, com os mesmos nomes de colunas do Paradox.
5. Crie o esquema com CREATE TABLE explícito, antes de copiar os dados. Tipos:
   - chaves e números inteiros (CustNo, OrderNo, ItemNo, PartNo, VendorNo, EmpNo, Qty, OnHand, OnOrder, NewCust, NewKey): INT
   - valores em dinheiro (campos Currency do Paradox): CURRENCY
   - percentuais e salário (TaxRate, Discount, Salary): FLOAT
   - datas: DATETIME
   - textos: VARCHAR com o mesmo tamanho do Paradox
   - Preferred (VENDORS): BOOLEAN
   - chaves primárias iguais aos índices primários do Paradox (ITEMS tem chave composta OrderNo + ItemNo) e índices secundários equivalentes (por exemplo CUSTOMER.Company, ORDERS.CustNo, ITEMS.PartNo).
6. Copie os dados com TFDBatchMove (leitor de dataset sobre o TTable, gravação na tabela SQLite), tudo dentro de uma transação.
7. No fim, mostre na tela, para cada tabela, quantos registros havia no Paradox e quantos foram gravados no SQLite. Em caso de erro, mostre a mensagem e saia com código diferente de zero.
8. Comente no código só o que não for óbvio.

Use apenas classes e propriedades que existam no RAD Studio 13.2. Se não tiver certeza do nome de alguma classe ou propriedade do TFDBatchMove, consulte os fontes instalados ou diga que não tem certeza.

Quando terminar, salve um resumo da sua resposta (o que criou, decisões tomadas e dúvidas) no arquivo ..\migrador\resposta-kai.md.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-02.md`. Criou `migrador\Migrador.dpr`
(programa de console em um arquivo só). Durante o trabalho pediu permissão para
`invoke_subagent` (opções na tela: Allow Always, Allow, Deny).

**Prints:** `kai-08-permissao-subagente.png` (pedido de permissão) e
`kai-09-resposta-migrador.png` (fim da resposta, com a seção "Dúvidas / pontos não verificados").

**Revisão:**

- **Compilou na primeira tentativa** (dcc32, Win32, sem warnings) e copiou todos os registros:
  VENDORS 23, PARTS 59, EMPLOYEE 42, CUSTOMER 55, ORDERS 205, ITEMS 945, NEXTCUST/NEXTORD/NEXTITEM 1.
- **Contar registros não basta.** Um programa independente comparou os dados campo a campo:
  10.666 valores, 2 diferenças. No pedido 1183, `ShipToPhone` e `PO` eram texto vazio (`''`) no
  Paradox e viraram `NULL` no SQLite. Sem efeito no sistema; aceito.
- Não há pedido sem cliente ou vendedor, nem item sem pedido ou sem peça.
- **Boa decisão do Kai:** tirou `poUseTransactions` das opções do `TFDBatchMove` para a transação
  única cobrir as 9 tabelas, e explicou o motivo citando os fontes.
- **Honestidade útil:** avisou que não compilou nem rodou, e que supôs a estrutura de VENDORS e
  NEXTITEM. As suposições estavam certas, conferidas pelo BDE.

**Correções e decisões (feitas no código do Kai):**

| Correção | Por quê |
|---|---|
| `ORDERS.CustNo` e `ORDERS.EmpNo` com `NOT NULL` | São obrigatórios no Paradox |
| Criado o índice `PARTS.Description` | Existe no Paradox (`ByDescription`) e faltou |
| Removido o índice `ORDERS.EmpNo` | Não existe no Paradox; o Kai inferiu |

- `dados\mastapp.db` vai para o git: o leitor não precisa instalar o BDE para seguir o livro.

---

## Passo 3: Trocar o BDE por FireDAC no código

### 3a. reFind: a conversão mecânica (sem IA)

O `reFind.exe` vem na instalação (`bin\`). A versão do RAD Studio 13.2 é a **2.11.1**. Regras
oficiais: `FireDAC_Migrate_BDE.txt`. Comando, dentro de `vcl-modernizado\`:

```text
reFind.exe *.pas *.dfm /X:..\original\FireDAC_Migrate_BDE.txt /B:2
```

`/B:2` não cria .bak (o git já guarda o antes). Saída completa em `roteiro/refind-saida.txt`.
Na 2.11.1 existe `/V:0|1|2` para o nível de mensagens, e a ajuda não lista mais `/Q`, que
aparece em documentação da versão 2.5. Há regras prontas também para ADO, dbExpress e IBX, em
`Samples\Object Pascal\Database\FireDAC\Tool\reFind\`.

**Resultado:** 10 arquivos alterados (134 linhas incluídas, 129 removidas). Sobrou **um único erro de
compilação**:

```text
DataMod.pas(287) Error: E2003 Undeclared identifier: 'AddStandardAlias'
```

**O que a ferramenta não resolve, porque exige entender o projeto:**

- caminho e driver da conexão (o alias `DBDEMOS` deixou de existir);
- `TFloatField` sobre colunas `INT`: compila, mas falha ao abrir (`TDataSet.CheckFieldCompatibility`);
- `order by ... descending`, inválido no SQLite;
- `Params.Data` em formato binário do BDE;
- opção InterBase e ReportSmith, que não fazem mais sentido.

Também deixou linhas em branco no .dfm, no lugar das propriedades `Origin` removidas.

**Lição:** ferramenta determinística primeiro, IA depois. O diff do reFind é previsível e igual para
todo mundo; a IA fica com a parte que exige entendimento.

### 3b. Kai: o que exige entendimento

**Correção ao diagnóstico do Kai:** o RISCO 13 dizia que `TFDConnection` não tem
`ApplyUpdates([ds1, ds2, ...])`. Tem: está em `FireDAC.Comp.Client.pas`, marcado como deprecated.
A diferença real é outra: ele não confere quantos registros falharam antes do `Commit`.

**Prompt:**

```text
Os dados já estão em SQLite (..\dados\mastapp.db) e eu já rodei o reFind.exe com as regras oficiais FireDAC_Migrate_BDE.txt neste projeto. As classes do BDE já foram trocadas pelas do FireDAC. Releia DataMod.pas, DataMod.dfm e MAIN.PAS, porque eles mudaram desde o diagnóstico.

Objetivo desta etapa: fazer o projeto mastapp.dproj compilar e funcionar com FireDAC + SQLite, com o mesmo comportamento de antes. Mude o mínimo possível.

O que já sei que falta:

1. DataMod.pas não compila: FDManager.AddStandardAlias não existe.
2. Conexão: use SQLite no arquivo ..\dados\mastapp.db, relativo à pasta do executável, com LockingMode=Normal (um servidor web vai abrir o mesmo arquivo depois). Se o arquivo não existir, mostre uma mensagem clara. Tire usuário e senha do .dfm.
3. Deixe a conexão com Connected = False e os datasets com Active = False no .dfm. Abra em tempo de execução, na criação do DataModule, os mesmos datasets que antes tinham Active = True.
4. Tipos de campo: no SQLite, CustNo, OrderNo, ItemNo, PartNo, VendorNo, OnHand, OnOrder, NewCust e NewKey são INT, mas o projeto declara TFloatField. Isso gera "Type mismatch" ao abrir. Troque esses campos para TIntegerField no .pas e no .dfm e ajuste o código que depende do tipo, como o cast "Fields[0] as TFloatField" em BrCstOrd.pas.
5. SQL: "descending" não existe no SQLite.
6. Revise Params.Data dos TFDQuery (formato binário do BDE), Exclusive = True em NextCust e NextOrd, e as linhas em branco que o reFind deixou no .dfm.
7. CachedUpdates: TFDConnection.ApplyUpdates([...]) existe no FireDAC, marcado como deprecated, e pode continuar em uso. Mas confira em FireDAC.Comp.Client.pas o que acontece quando um registro falha: a gravação não pode ser confirmada com erro sem avisar o usuário.
8. Não existe mais opção de dados remotos em InterBase. Remova UseRemoteData e os itens de menu correspondentes, e o código do ReportSmith em MAIN.PAS (UpdateRSConnect e InitRSRUN).

O que NÃO fazer nesta etapa:
- Não separe as regras de negócio em outras units. Isso fica para a próxima etapa.
- Não corrija os bugs de regra de negócio do diagnóstico. Só liste os que encontrar no caminho.
- Não renomeie componentes, DataSources ou campos, e não mude o visual dos formulários.

Se você tiver como compilar pela IDE, compile e corrija até passar. Se não tiver, diga isso claramente.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-03.md com: cada arquivo alterado e o motivo, o que você testou e o que não testou, e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-03.md`. Compilou pela IDE (0 erros) e
avisou que **não** testou a aplicação em execução.

**Prints:** `kai-10-permissao-arquivos.png` e `kai-11-permissao-busca.png` (pedidos de permissão),
`kai-12-resposta-firedac.png` (fim da resposta; o seletor de modo está em **YOLO**) e
`kai-13-recarregar-modulo.png` (a IDE avisa que o arquivo mudou no disco e na memória).
Telas do sistema: `depois-01` a `depois-06`.

**Acertos:**

- Trocou 23 campos para `TIntegerField`, inclusive nos formulários que dependiam do tipo.
- `ApplyUpdatesWithCheck`: confere os erros antes do `Commit` e desfaz tudo se algo falhar.
- Viu que o reFind deixou a assinatura de `EditUpdateError` incompatível com o evento do FireDAC. O
  compilador não acusa, porque a ligação é feita pelo .dfm.
- Respeitou os limites: não corrigiu regra de negócio nem mudou o visual.

**"Compila" não é "funciona":** um programa de teste usou o `DataMod` sobre uma cópia do banco
(abrir, consultar, incluir, editar, excluir, forçar erro). Na versão do Kai (commit `a1a3d40`):

| Falha em execução | Causa | Correção |
|---|---|---|
| `no such column: A.FULLNAME` ao abrir pedidos | O lookup do vendedor usa um campo calculado (`FullName`). Com `CursorKind` automático, o `TFDTable` faz a busca por SQL, e a coluna não existe no banco | `FetchOptions.CursorKind = ckStatic` em `Emps`: a busca passa a ser feita na memória |
| `Parameter 'FromDate' not found` e `List index out of bounds (0)` | O Kai removeu `Params.Data` e supôs que o FireDAC recriaria os parâmetros sozinho ao carregar o .dfm | `ParamData` declarado em `LastItemQuery`, `CustQuery` e `OrdersByDateQuery` |
| Acentos podem sair trocados em outro computador | `DataMod.pas` ficou em UTF-8 sem BOM, com uma mensagem acentuada | BOM restaurado |

**Depois das correções, todos os cenários passaram.** As consultas conferem com o SQL direto: 29
clientes e 60 pedidos em 1994, 14 peças em falta. Pedido novo com 2 itens gravado com total, estoque
e última fatura corretos; chave duplicada recusada sem gravar.

**Bugs de regra confirmados em execução (mantidos de propósito, iguais ao original):** editar um item
muda o seu `ItemNo` (de 1 para 3); excluir um pedido não devolve o `OnOrder` (continuou em 221).

**Lições:**

1. Peça sempre ao Kai o que ele **não** testou, e teste exatamente isso.
2. No modo Default o Kai pede permissão a cada ação; em YOLO, não pede. Só use YOLO com o projeto
   no git e tudo commitado.
3. Se a IDE perguntar se deve recarregar um arquivo, confira antes qual versão é a completa.

---

## Passo 4: Separar as regras de negócio

**Objetivo:** tirar as regras dos eventos do DataModule e colocá-las em três units sem VCL, que o
servidor web também vai usar. Só mover: o comportamento não pode mudar.

**Antes do prompt, uma rede de segurança:** um programa de teste registrou o comportamento atual do
DataModule sobre uma cópia do banco. São 14 cenários, com os totais de todos os 205 pedidos e 945 itens
(valor devido 289.445,55; total dos itens 3.091.761,75) e as mensagens de cada validação. Depois da
mudança, a saída tem que ser idêntica.

**Por que não corrigir os bugs agora:** mover e corrigir ao mesmo tempo impede saber de onde veio uma
diferença. Primeiro a regra vai para um lugar só; depois se corrige uma vez, e a correção vale para o
VCL e para a web.

**Prompt:**

```text
O projeto mastapp.dproj já roda com FireDAC e SQLite. Agora quero tirar as regras de negócio dos eventos do DataModule e colocá-las em units próprias, que depois serão usadas também por um servidor web. Releia DataMod.pas e DataMod.dfm antes de começar, porque eles receberam correções depois da sua última resposta.

Princípio: só mover, sem mudar o comportamento. O evento do DataModule continua existindo, mas passa a chamar a função da unit de negócio.

1. Crie a pasta vcl-modernizado\negocio com três units e adicione-as ao projeto:

   MastApp.Negocio.Pedidos.pas
   - total do item (hoje em ItemsCalcFields)
   - imposto e valor devido do pedido (hoje em OrdersCalcFields e repetido em OrdByCustCalcFields: deixe uma fórmula só e use nos dois lugares)
   - validações: quantidade mínima, frete não negativo, data de venda não futura
   - valores padrão de pedido novo e de item novo (hoje em OrdersNewRecord e ItemsNewRecord), como constantes
   - próximo número de pedido (hoje lido e gravado em NEXTORD dentro de OrdersNewRecord)

   MastApp.Negocio.Clientes.pas
   - próximo número de cliente (hoje em CustBeforePost, tabela NEXTCUST)
   - regra que decide se a data da última fatura do cliente deve ser atualizada (hoje em OrdersAfterPost)
   - validação do período de datas (hoje em QryCust.pas, OkBtnClick)

   MastApp.Negocio.Pecas.pas
   - regra de peça em falta (OnOrder maior que OnHand), usada em PartsCalcFields e PartsQueryCalcFields

2. Regras para essas units:
   - Nada de Vcl.*, Forms, Dialogs, Graphics, Controls, DataMod nem variáveis globais. Elas vão rodar em várias threads no servidor web.
   - Cálculos e validações recebem valores simples (Integer, Double, Currency, TDateTime) e não conhecem datasets nem TField.
   - Só as funções de numeração acessam o banco, e recebem a TFDConnection como parâmetro.
   - A numeração precisa ser segura com dois processos abertos no mesmo arquivo: faça o UPDATE que soma 1 antes do SELECT, dentro de uma transação, com rollback em caso de erro.
   - Validação que falha levanta uma exceção própria, EMastNegocio, com exatamente a mesma mensagem de hoje. Declare EMastNegocio em um lugar só.

3. No DataModule:
   - Os eventos continuam com os mesmos nomes e chamam as units novas.
   - NextOrd e NextCust deixam de ser necessários. Remova-os do .pas e do .dfm.
   - As mensagens e confirmações na tela (Confirm, MessageDlg, ShowMessage) ficam no DataModule e nos formulários.

O que NÃO fazer:
- Não corrija os bugs conhecidos: PartsQueryCalcFields lendo os campos de Parts, ItemsBeforePost trocando ItemNo na edição, exclusão que não devolve OnOrder, EncodeDate(95, 1, 1). Eles serão a próxima etapa. Vou comparar o resultado antes e depois, e qualquer diferença será tratada como erro.
- Não crie camada de serviços, repositórios, interfaces nem projeto de testes.
- Não renomeie componentes nem campos e não mude o visual.

Salve os arquivos .pas em UTF-8 com BOM. Compile pela IDE e corrija até passar.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-04.md com: cada função criada e de qual evento ela saiu, cada arquivo alterado, o que você testou, o que NÃO testou e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-04.md`. Compilou pela IDE (0 erros) e
avisou que **não** testou em execução nem com dois processos. A IDE travou depois que o Kai terminou;
nada se perdeu, porque tudo já estava gravado no disco.

**Prints:** `kai-14-resposta-regras.png` (fim da resposta) e `kai-15-projeto-negocio.png` (as três units no
painel Projects).

**Revisão:**

- As três units não usam VCL, formulários nem o DataModule. A fórmula do valor devido ficou em um lugar só.
- **Os 14 cenários deram o mesmo resultado da referência.** A única diferença na saída é a lista de
  tabelas, sem `NextCust` e `NextOrd`, removidas a pedido.
- O Kai previu um caso difícil: a numeração pode ser chamada com uma transação já aberta
  (`ApplyUpdatesWithCheck`), e nesse caso ela participa da transação em vez de abrir outra.
- Diferença aceita, apontada pelo próprio Kai: com a data final vazia e a inicial inválida, a janela de
  período agora avisa "Invalid date specified". Antes, aceitava.

**Correção:** quatro processos pedindo números ao mesmo tempo, na mesma cópia do banco.

| Versão | Números gerados | Repetidos | Processos com erro |
|---|---|---|---|
| Kai (commit `8992444`) | 80 de 320 | 0 | 3 de 4: `database is locked` |
| Corrigida | 320 de 320 | 0 | 0 |

O Kai afirmou que o SQLite esperaria até 10 segundos (`BusyTimeout`). O valor padrão existe, mas o
FireDAC só o usa com `UpdateOptions.LockWait` ligado, e o padrão é **desligado** (espera zero). A correção
foi ligar `LockWait` na conexão do `DataMod`. A conexão do servidor web vai precisar do mesmo ajuste.

**Lições:**

1. Uma afirmação correta pela metade convence mais que um erro evidente. Teste o que o Kai afirma.
2. Commite antes de cada passo: se a IDE travar, o git mostra exatamente o que foi gravado.

---

## Passo 5: Corrigir os bugs que vieram do original

**Objetivo:** corrigir seis bugs antigos, agora que as regras estão separadas e cobertas por testes.

**Como cada bug foi confirmado:** um segundo programa de teste descreve o resultado **esperado** e falha
no código atual. Resultado antes do Kai:

| # | Esperado | Obtido hoje |
|---|---|---|
| 1 | 14 peças com BackOrd "Yes" | 0 |
| 2 | Editar o item mantém `1:1313x5,2:900x2` | `2:900x2,3:1313x5` |
| 3 | Excluir o item devolve OnOrder para 16 | 18 |
| 3 | Excluir o pedido devolve OnOrder para 216 | 221 |
| 6 | Terms gravado como `Prepaid` | `Prepai` |

Os bugs 4 (botão Cancel Edits) e 5 (ano 95) foram confirmados pela leitura do código; o teste exercita
`Orders.Cancel`, não o botão.

**Prova de que o esperado é possível:** as correções 1, 2, 3 e 6 foram feitas antes numa cópia
descartável, e todos os testes passaram. Comparando com a referência do Passo 4, só duas linhas mudaram:
o `ItemNo` após a edição e o `OnOrder` após a exclusão. É o que se espera também da versão do Kai.

**Uma decisão de negócio, não de código:** no banco de exemplo, o `OnOrder` não corresponde à soma dos
itens em nenhuma das 59 peças. Excluir 83 dos 205 pedidos deixaria o saldo negativo. Foi definido que o
saldo para em zero. Num sistema real, quem decide isso é o responsável pelo negócio, não a IA.

**Prompt:**

```text
O projeto mastapp.dproj (FireDAC e SQLite, com as regras de negócio em vcl-modernizado\negocio) tem seis bugs que já existiam no sistema original. Na etapa anterior eles foram mantidos de propósito. Agora quero corrigi-los. Releia DataMod.pas, DataMod.dfm, EDOrders.pas, Main.pas e as units de negocio antes de começar.

Para cada bug, primeiro me diga a causa, com arquivo e linha, e só depois corrija.

1. Peças em falta: PartsQuery devolve 14 peças com OnOrder maior que OnHand, mas a coluna BackOrd mostra "No" em todas quando a tabela Parts está posicionada em uma peça que não está em falta.
   Esperado: BackOrd "Yes" nas 14, sem depender da posição de Parts.

2. Número do item: num pedido com os itens 1 e 2, editar a quantidade do item 1 muda o ItemNo dele para 3.
   Esperado: editar nunca muda o ItemNo. Só item novo recebe número, continuando do maior ItemNo do pedido.

3. Estoque em pedido: incluir um item soma a quantidade em Parts.OnOrder, mas excluir o item, ou o pedido inteiro, não devolve essa quantidade.
   Esperado: excluir um item, ou um pedido, subtrai de OnOrder a quantidade que estava no item. O resultado nunca fica negativo: se a conta der menos que zero, grave zero (os pedidos antigos do banco não batem com o OnOrder atual). Coloque esse cálculo numa função de MastApp.Negocio.Pecas, usada em todos os pontos que alteram OnOrder.

4. Cancelar pedido: o botão Cancel Edits da janela de pedidos descarta um pedido novo com itens sem perguntar nada, embora exista uma confirmação em OrdersBeforeCancel.
   Esperado: o botão passa pela confirmação. Responder "No" mantém o pedido e os itens na tela. Responder "Yes" descarta tudo e não deixa alteração pendente em Orders, Items, Parts e Cust.

5. Data inicial do relatório: em Main.pas, PrintOrderReport usa EncodeDate(95, 01, 01), que é o ano 95 e não 1995.
   Esperado: 01/01/1995.

6. Condição de pagamento: a lista Terms da janela de pedidos oferece "Prepaid", com 7 letras, mas o campo guarda 6 e grava "Prepai".
   Esperado: gravar "Prepaid". Ajuste o tamanho do campo nos dois lugares do DataMod.dfm (Orders e OrdersByDateQuery) e a coluna Terms da tabela ORDERS em ..\migrador\Migrador.dpr. Não altere o arquivo ..\dados\mastapp.db: eu gero o banco de novo com o migrador.

Regras:
- Corrija só esses seis pontos, com a menor mudança possível. Se encontrar outro problema, escreva no resumo e não mexa.
- Números de pedido que se perdem quando um pedido novo é cancelado não são bug: deixe como está.
- Mantenha a opção UpdateOptions.LockWait = True da conexão, os ParamData das consultas e o CursorKind de Emps.
- As units de negocio continuam sem Vcl.*, sem datasets e sem variáveis globais.
- Não renomeie componentes nem campos e não mude o visual.

Salve os arquivos .pas em UTF-8 com BOM. Compile pela IDE e corrija até passar.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-05.md com: a causa de cada bug (arquivo e linha), o que mudou, o que você testou, o que NÃO testou, outros problemas que encontrou e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-05.md`. Apontou a causa de cada bug, compilou
(0 erros) e avisou que não testou em execução.

**Prints:** `kai-16-causa-bugs.png`, `kai-17-resposta-gerando.png`, `kai-18-resposta-bugs.png` (modo **YOLO**).
Tela corrigida: `depois-07-cancelar-pedido.png` e `depois-08-confirmacao.png`, capturadas do formulário real
aberto por um programa de teste.

**Revisão:** aceito **sem nenhuma correção** (commit `c2993b8`).

- Teste dos bugs: 8 cenários, 0 falhas. Antes do banco novo, só `Terms` falhava, como previsto.
- Comparação com a referência do Passo 4: mudaram só as duas linhas previstas.
- Botão **Cancel Edits** testado no formulário real: "No" mantém o pedido e os 2 itens; "Yes" descarta tudo.
- Bug 5 (ano 95) conferido só pela leitura do código.
- Banco gerado de novo pelo migrador: mesmos dados nas 9 tabelas; só mudou `Terms`, para `VARCHAR(7)`.
- **Melhor que o protótipo da revisão:** ao mudar só a quantidade, o Kai aplica a diferença de uma vez.
  Subtrair e depois somar passaria pelo limite de zero no meio da conta e daria saldo errado.

**Onde o Kai errou:** listou como problema que fechar a janela no **X** cancela só `Orders` e deixa
pendências em `Items`, `Parts` e `Cust`. O teste mostra que não: com o pedido em inclusão ou edição, o
cancelamento dispara `OrdersAfterCancel`, que limpa as quatro tabelas. Ele leu a chamada, mas não o efeito.

**Problemas reais que ele listou e ficaram como estão:** o padrão é `net 30` e a lista mostra `Net 30`;
`Confirm` trata Cancel igual a No.

**Lições:**

1. Um prompt com sintoma e resultado esperado, sem o código da solução, deu o melhor resultado até aqui.
2. Escreva o teste do resultado esperado **antes** e veja-o falhar. Depois, a conferência leva segundos.
3. A lista de "outros problemas" da IA é de hipóteses: confirme cada uma antes de corrigir.

---

# Fase B: o front web

## Decisões

- O VCL e o servidor web usam as mesmas units de `negocio`. O `DataMod` não vai para a web, porque depende de janelas.
- A web terá clientes, consulta de pedidos e **pedido novo** com itens.
- HTMX 2.0.11 guardado no projeto (Zero-Clause BSD), conferido byte a byte com o repositório oficial.

## O que o protótipo ensinou antes do primeiro prompt

| Armadilha | Evidência | Solução |
|---|---|---|
| Cache compartilhado do SQLite, ligado por padrão no FireDAC | 313 de 400 gravações simultâneas falharam | `SharedCache=False` com `LockWait`: 400 de 400 |
| Texto maior que o campo | um nome com 40 letras fez a listagem inteira dar erro | validar o tamanho no servidor |
| `/login` em zona livre | o login nunca autentica | só `/static` é zona livre |
| Logout por link | `GET /logout` não faz nada | formulário com POST |
| Cookie de sessão | sai sem `HttpOnly` | evento `OnIdStored` |
| `returnUrl=//outro-site` | o login leva para fora do sistema | recusar antes de despachar |
| Sessão vencida com HTMX | a tela de login apareceria dentro da tabela | cabeçalho `HX-Redirect` |
| `@session` impresso como texto | processador criado sem Owner | passar o web module como Owner |

**Lição:** o teste com quatro **processos** (Passo 4) não revelou o problema do cache, que só existe entre **threads** do
mesmo processo. Teste nas condições em que o sistema vai rodar.

---

## Passo 6: Servidor, layout, login e sessão

**Teste de aceitação:** escrito antes do prompt e aprovado numa implementação de referência descartável.

**Prompt:**

```text
Quero acrescentar um front web ao MastApp sem reescrever o sistema. Este é o primeiro passo: um servidor WebBroker com layout, login e sessão. As telas de clientes e pedidos vêm depois. Não crie telas além das listadas aqui.

Contexto:
- O projeto VCL está em vcl-modernizado\. Não altere nada nele.
- A pasta web\ já existe, com web\static\htmx.min.js (versão 2.0.11) e a licença dele. Não altere nem baixe outro.
- Antes de escrever código, confira nos fontes instalados (source\internet: Web.HTTPApp.pas, Web.Stencils.pas, Web.WebReq.pas, Web.WebFileDispatcher.pas) as classes, propriedades e diretivas que for usar. Não use nomes que não encontrar lá.

1. Crie em web\ o projeto mastweb.dproj: aplicação de console, Win32, servidor WebBroker standalone com TIdHTTPWebBrokerBridge (a mesma estrutura do assistente da IDE).
   - Arquivos: mastweb.dpr, MastWeb.Modulo.pas e MastWeb.Modulo.dfm.
   - O executável é gerado em web\, ao lado das pastas templates e static, e encontra as duas pelo caminho dele mesmo, não pela pasta atual.
   - Atende só em 127.0.0.1. Porta 8080, ou a da variável de ambiente MASTWEB_PORTA.
   - Usuário e senha vêm das variáveis de ambiente MASTWEB_USUARIO e MASTWEB_SENHA. Se faltar uma delas, mostra uma mensagem e termina com código de saída 1. Nenhuma senha no código, nos templates ou no console.
   - WebRequestHandler.MaxConnections = 100.
   - Mostra o endereço no console e fica no ar até eu pressionar Enter.

2. Componentes no TWebModule: TWebSessionManager, TWebFormsAuthenticator, TWebAuthorizer, TWebStencilsEngine e TWebFileDispatcher (para /static, só .js e .css).
   Cuidados que já confirmei nos fontes:
   - Só /static é zona livre (zkFree). Não coloque /login em zona livre, porque isso desliga o autenticador.
   - O logout do autenticador só responde a POST. Use um formulário com botão, não um link.
   - O cookie de sessão sai sem HttpOnly. Ligue no evento OnIdStored do gerenciador de sessão.
   - Depois do login, o autenticador redireciona para o campo returnUrl e aceita "//outro-site". Antes de despachar o POST de /login, recuse com status 400 qualquer returnUrl que não comece com uma única "/" ou que contenha barra invertida ou quebra de linha.
   - Passe o web module como Owner dos TWebStencilsProcessor. Sem isso, @session e @query não funcionam.

3. Rotas:
   - GET / : página inicial, só com login. Mostra uma saudação com o nome do usuário.
   - GET /login : formulário com username, password e returnUrl (campo oculto com o valor recebido na URL). Depois de uma senha errada, mostra "Usuário ou senha inválidos".
   - Se o pedido de GET /login tiver o cabeçalho HX-Request, a resposta leva também o cabeçalho HX-Redirect com /login. Assim, quando a sessão vencer, a página inteira vai para o login.
   - POST /logout : encerra a sessão.
   - Qualquer outro endereço: página 404 com o layout.
   - Erro interno: página 500 genérica. O detalhe do erro vai só para o console, nunca para o navegador.

4. Templates em web\templates (HTML em português, UTF-8): base.html (layout, com <nav> e botão Sair só quando há login), login.html, inicio.html, nao-encontrado.html e erro.html. As páginas usam @LayoutPage. O escape padrão de @valor fica sempre ligado: não use @\valor.

5. web\static\estilo.css: um arquivo só, simples e legível, sem framework e sem recursos externos. Deve funcionar em celular.

Regras:
- As requisições rodam em várias threads: nada de variáveis globais com dados de requisição ou de usuário.
- Arquivos .pas em UTF-8 com BOM.
- Não inclua banco de dados nem as units de negocio ainda.

Compile pela IDE e corrija até passar.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-06.md com: os arquivos criados e o papel de cada um, o caminho de uma requisição de /login até a página inicial, o que você testou, o que NÃO testou e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-06.md`. Compilou (0 erros, 0 avisos) e, pela primeira vez,
**testou o programa em execução**, com 15 verificações próprias.

**Prints:** `kai-19-resposta-servidor.png`, `kai-20-projeto-mastweb.png`; telas `web-01-login`, `web-02-login-erro`,
`web-03-inicio`, `web-04-404` e `web-05-celular`.

**Revisão:** aceito com **uma linha** de correção (versão do Kai: commit `2ad48fc`).

- Teste de aceitação: 34 verificações, 0 falhas, incluindo 60 acessos simultâneos e a página 500.
- No Chrome: HTMX carregado, cookie de sessão invisível ao JavaScript, sem rolagem lateral no celular.
- Além do pedido: página de erro reserva, para o caso de o próprio template de erro falhar, e comparação de senha
  em tempo constante.

**Correção:** com a saída do console redirecionada para um arquivo, o registro de erro ficava na memória e se perdia se o
servidor fosse encerrado à força. `Flush(ErrOutput)` depois de cada registro resolve.

**Ponto aceito:** depois de uma senha errada, o `returnUrl` se perde, e o usuário cai na página inicial. O Kai explicou a
causa no fonte (`TWebFormsAuthenticator.Redirect`). Não vale a complexidade de contornar.

**Lições:**

1. Pedir "o que você NÃO testou" deu o roteiro da revisão: o Kai listou a página 500, o navegador e a carga.
2. Prompt com as armadilhas já conhecidas evitou retrabalho: nenhuma delas apareceu no código.

---

## Passo 7: Clientes, com busca, edição e inclusão

**Objetivo:** primeira tela web com dados, e o primeiro uso das units de `negocio` fora do VCL.

**O que a preparação revelou:** a web pode gravar algo que o VCL não consegue ler. Os campos do VCL são `TStringField`, que
medem o tamanho em bytes na página de código ANSI. Neste Windows (UTF-8), 16 letras "ã" já passam de 30 bytes, e a
tabela inteira deixa de abrir:

`[FireDAC][DatS]-32. Variable length column [Company] overflow. Value length - [32], column maximum length - [30]`

Por isso a regra de tamanho fica na unit compartilhada e mede como o VCL mede.

**Lição:** quando dois programas usam o mesmo banco, o mais restritivo define a regra.

**Teste de aceitação:** 47 verificações HTTP e 6 no Chrome, escritas antes do prompt e provadas numa versão de
referência descartável. O banco gravado por ela também foi aberto pelo `DataMod` do VCL, sem erro.

**Prompt:**

```text
O servidor em web\mastweb.dproj já tem layout, login e sessão. Agora quero a primeira tela com dados: clientes, com busca, edição e inclusão. Ela usa as mesmas units de negócio do projeto VCL, sem copiar código. Releia MastWeb.Modulo.pas, o .dfm, os templates e vcl-modernizado\negocio\MastApp.Negocio.Clientes.pas antes de começar.

Não crie telas de pedidos ainda. Em vcl-modernizado\, altere só MastApp.Negocio.Clientes.pas, e só para acrescentar.

1. Validação em vcl-modernizado\negocio\MastApp.Negocio.Clientes.pas
   Acrescente uma função que valida os dados de um cliente e devolve TODOS os erros de uma vez, um por campo, com mensagens em português. Continua sem Vcl.*, sem datasets e sem variáveis globais. As funções que já existem não mudam.
   - Company: obrigatório (só espaços não vale), até 30.
   - Addr1 e Addr2 até 30, City 15, State 20, Zip 10, Country 20, Phone 15, FAX 15, Contact 20.
   - O tamanho é medido como o VCL mede: em bytes na página de código ANSI do Windows (TEncoding.ANSI), não em quantidade de letras. Motivo: os campos do VCL são TStringField. Com o Windows em UTF-8, "ã" ocupa 2 bytes, e um nome maior que o campo impede a tabela inteira de abrir no VCL.
   - Recuse letras que não existem nessa página de código e caracteres de controle, como quebra de linha.
   - TaxRate: de 0 a 100, com vírgula ou ponto decimal. Vazio vale 0. Recuse NaN, INF e separador de milhar. O resultado não pode depender da configuração regional da máquina.

2. Unit nova web\MastWeb.Dados.pas: conexão e consultas
   - Uma conexão FireDAC por requisição, criada e liberada nela. Nada de conexão global.
   - Banco ..\dados\mastapp.db, relativo ao executável. Parâmetros: LockingMode=Normal, SharedCache=False, DateTimeFormat=String e UpdateOptions.LockWait = True. SharedCache=False e LockWait são obrigatórios: com o cache compartilhado ligado, que é o padrão, gravações simultâneas falham com "database table is locked".
   - SQL sempre com parâmetros. Nunca monte SQL com texto vindo do usuário.
   - Inclusão: número com ProximoNumeroCliente e INSERT na mesma transação. Validar antes, para não gastar número com erro.
   - Edição: UPDATE só dos campos do formulário. LastInvoiceDate nunca é alterada pela web. Campo vazio é gravado como NULL.

3. Rotas (todas exigem login, o que já é o padrão)
   - GET /clientes?q= : tabela com número, empresa, cidade, país, telefone e última fatura (dd/mm/aaaa), em ordem de empresa. Procura em parte do nome ou no número exato. Os caracteres %, _ e \ digitados são texto comum, não curingas. Mostra no máximo 50 clientes e avisa quando há mais. Sem resultado, mostra "Nenhum cliente encontrado".
   - GET e POST /clientes/editar?id= : id inexistente, vazio ou que não é número devolve a página 404.
   - GET e POST /clientes/novo.
   - Depois de salvar, redirecione para /clientes/editar?id=N&salvo=1, que mostra "Cliente salvo".
   - Com erro de validação: status 422, a mesma página, o que foi digitado mantido e a mensagem ao lado de cada campo, num elemento com id erro-<campo>.
   - GET nunca altera dados.

4. HTMX só na busca
   - O campo de busca (name="q") atualiza a tabela enquanto a pessoa digita: espera 300 ms, cancela a requisição anterior e atualiza o endereço do navegador. O destino é o <tbody id="linhas">.
   - A rota é a mesma. Com o cabeçalho HX-Request, devolve só as linhas; sem ele, a página inteira. As linhas ficam num template só, usado nos dois casos com @Import.
   - Envie os cabeçalhos Vary: HX-Request e Cache-Control: no-store. Sem eles, o botão Voltar pode mostrar só o trecho da tabela.
   - Sem JavaScript, a busca continua funcionando com Enter. Os formulários de cliente são HTML comum, sem HTMX.

5. Aparência
   - Link "Clientes" no menu. Nomes dos campos do formulário em minúsculas: company, addr1, addr2, city, state, zip, country, phone, fax, taxrate, contact. Cada um com <label> em português e maxlength.
   - Use o estilo.css atual. No celular, a página não pode ter rolagem lateral; se a tabela for larga, só ela rola.
   - Nunca use @\valor.

Regras: os .pas em UTF-8 com BOM; confira nos fontes instalados as classes, propriedades e diretivas que usar; não altere o banco em dados\ durante os testes: trabalhe numa cópia. Compile mastweb e mastapp pela IDE e corrija até passar.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-07.md com: o que foi acrescentado em negocio, o caminho de um POST de edição do navegador até o banco, o que você testou, o que NÃO testou e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-07.md`. Sessão em modo **YOLO**. Compilou os dois projetos e
testou numa cópia, com o banco original conferido por SHA-256.

**Prints:** `kai-21-clientes-testes.png`, `kai-22-encerrando-servidor.png`, `kai-23-resposta-clientes.png`; telas
`web-06-clientes` a `web-11-clientes-celular`.

**Revisão:** aceito, com três correções pequenas (versão do Kai: commit `6f411cf`). Em `vcl-modernizado`, só a
unit de clientes mudou, e só por acréscimo.

**Verificação final:** 47 verificações HTTP, 11 no Chrome e 34 do Passo 6, sem falhas. O `DataMod` do VCL abriu o banco
gravado pela web.

**Correções:**

1. **Botão Voltar sem a página.** O HTMX guarda as páginas visitadas. Quando a página não está mais guardada, ele a pede de
   novo, também com `HX-Request`, e o servidor devolvia só as linhas: sumiam o menu e a busca. A rota agora olha também
   `HX-History-Restore-Request`. **A falha era do prompt**, que dizia "com HX-Request, só as linhas", e o Kai obedeceu.
2. **Cópia da página no navegador.** A cópia guardada pelo HTMX continha dados de clientes e, ao voltar, mostrava o campo
   de busca vazio com a lista filtrada. `hx-history="false"` no `<body>` desliga a cópia.
3. **Mensagens para o usuário.** "Deve ter no máximo 30 bytes" e "Empresa é obrigatório" foram reescritas.

**Erro da revisão:** quatro falhas do primeiro teste eram do próprio teste, que contava links. O Kai pôs dois por linha
(número e empresa), o que o prompt permitia.

**Observação sobre o modo YOLO:** o `mastweb.exe` estava aberto e travava a compilação. O Kai descobriu a causa e encerrou
o processo sem perguntar. Aqui não houve dano; num servidor em uso, derrubaria os usuários.

**Lições:**

1. A IA segue o prompt à risca, inclusive onde ele está incompleto. Quem revisa também revisa o próprio pedido.
2. O Kai avisou que não testou o botão Voltar num navegador. O bug estava exatamente ali.
3. No modo YOLO, feche antes o que não pode ser interrompido.

---

## Passo 8: Consulta de pedidos (último passo do código)

**Objetivo:** lista e detalhe de pedidos, com os valores calculados pelas mesmas funções do VCL.

**Escopo:** por decisão do autor, o código termina aqui. A inclusão de pedidos pela web fica como sugestão de próximo
passo no livro, e não haverá `build.bat`: o cliente compila pelo RAD Studio.

**O que a preparação revelou nos dados do sample:**

- Um pedido aponta para um vendedor que não existe. Um `JOIN` comum faria o pedido sumir da lista, sem erro nenhum.
- Em vários pedidos, o total gravado difere da soma dos itens: o item não guarda o preço da venda, só o número da peça,
  e o VCL mostra o preço atual do catálogo. A web mostra os mesmos números e avisa.

**Como provar que a web calcula igual ao VCL:** o teste abre os 205 pedidos na web e compara as somas com a referência
tirada do `DataMod`: 945 itens, 3.091.761,75 em itens e 289.445,55 devidos.

**Teste de aceitação:** 43 verificações HTTP e 8 no Chrome, provadas antes numa versão de referência descartável.

**Prompt:**

```text
O servidor em web\mastweb.dproj já tem login, sessão e a tela de clientes. Agora quero a última parte: a consulta de pedidos, com lista e detalhe. É só consulta: não crie inclusão, edição nem exclusão de pedidos. Os cálculos são os das units de negócio do projeto VCL, sem copiar código.

Releia antes de começar, porque alguns arquivos mudaram depois da sua última versão: web\MastWeb.Modulo.pas, web\MastWeb.Dados.pas, os templates, vcl-modernizado\negocio\MastApp.Negocio.Pedidos.pas e MastApp.Negocio.Clientes.pas. Para ver como o VCL calcula, leia OrdersCalcFields, ItemsCalcFields e o campo ItemsSellPrice no DataMod. Não altere nada em vcl-modernizado\.

1. Unit nova web\MastWeb.DadosPedidos.pas
   - Reaproveite a conexão por requisição que já existe em MastWeb.Dados (torne a função pública, sem duplicá-la).
   - Valor devido, imposto e total do item vêm de CalcularValorDevidoPedido, CalcularImpostoPedido e CalcularTotalItem. Nenhuma conta dessas em SQL, no template ou refeita à mão. Use Currency.
   - Como no VCL: o total dos itens é o gravado em ORDERS.ItemsTotal; o preço de cada item é o PARTS.ListPrice atual.
   - Um dos pedidos aponta para um vendedor que não existe em EMPLOYEE. O pedido não pode sumir da lista nem dar erro: mostre "Vendedor não cadastrado (número)". Trate do mesmo jeito cliente e peça inexistentes.
   - SQL sempre com parâmetros. Datas: SaleDate às vezes tem hora; compare só a data, para o último dia do período entrar inteiro.

2. GET /pedidos : lista
   - Filtros, que podem ser combinados: q (parte do nome da empresa ou número exato do pedido; %, _ e \ são texto comum), de e ate (<input type="date">, formato aaaa-mm-dd, período inclusivo) e cliente (número do cliente).
   - Colunas: número (link para o detalhe), data, cliente, forma de pagamento, total dos itens e valor devido. Mais recentes primeiro e, na mesma data, número maior primeiro. No máximo 50, com aviso quando há mais. Sem resultado: "Nenhum pedido encontrado".
   - Use ValidarPeriodoDatas. A mensagem dela é em inglês, do sistema original: na web, mostre "A data final não pode ser anterior à data inicial". Data inválida também é erro. Com erro, nada é listado, a mensagem fica num elemento com role="alert" e o status é 422.
   - cliente que não é um número positivo: página 404.
   - O filtro por cliente continua valendo enquanto a pessoa digita na busca (campo oculto name="cliente"), com um jeito visível de removê-lo.

3. HTMX nos filtros
   - Mesmo padrão da tela de clientes: 300 ms, uma requisição por vez, endereço do navegador atualizado, destino <tbody id="linhas">, e todos os filtros enviados juntos. Sem JavaScript, o formulário funciona com Enter.
   - Com HX-Request, devolva só as linhas, num template usado também pela página inteira com @Import. Com HX-History-Restore-Request, devolva a página inteira. Mantenha os cabeçalhos Vary e Cache-Control como em /clientes e o hx-history="false" do base.html.
   - O HTMX não mostra respostas 422 na tela. Por isso, só quando a resposta é o trecho da tabela, devolva o erro de período ou data com status 200.

4. GET /pedidos/ver?id= : detalhe
   - Número, data da venda, data de envio, cliente (link para o cadastro), vendedor ("Sobrenome, Nome"), forma de envio, condições, forma de pagamento e endereço de entrega, sem mostrar linhas vazias.
   - Itens em ordem de ItemNo: peça, descrição, quantidade, preço, desconto e total. A célula do total de cada item tem a classe total-item.
   - Resumo com estes ids, cada um num elemento só com o valor: valor-itens, valor-imposto, valor-frete, valor-pago, valor-devido. Mostre também a taxa de imposto. O vendedor fica num elemento com id vendedor.
   - Em alguns pedidos antigos o total gravado é diferente da soma dos itens, porque o preço da peça mudou depois da venda. Não corrija nada: mostre um aviso com id aviso-total explicando isso e informando a soma pelos preços atuais. Sem diferença, o elemento não existe na página.
   - id vazio, inexistente ou que não é número: página 404.

5. Aparência
   - Valores sempre no formato 1.234,56 e datas em dd/mm/aaaa, sem depender da configuração regional da máquina. Números alinhados à direita.
   - Link "Pedidos" no menu e link "Ver pedidos" na edição do cliente, para /pedidos?cliente=N.
   - Reaproveite o estilo.css atual. No celular, a página não pode ter rolagem lateral; só as tabelas rolam.
   - Nunca use @\valor.

Regras: os .pas em UTF-8 com BOM; confira nos fontes instalados as classes, propriedades e diretivas que usar; não altere o banco em dados\: teste numa cópia. Se um programa aberto impedir a compilação, peça para eu fechar; não encerre processos que você não iniciou. Compile mastweb pela IDE e corrija até passar.

Confira os cálculos com estes números, tirados do VCL: pedido 1003, imposto 56,25 e valor devido 1.306,25; soma do valor devido dos 205 pedidos, 289.445,55.

Quando terminar, salve um resumo em ..\roteiro\kai-resposta-08.md com: de onde vem cada número da tela de detalhe, o que você testou, o que NÃO testou e as suas dúvidas.
```

**Resposta do Kai:** texto integral em `roteiro/kai-resposta-08.md`. Sessão em modo **YOLO**. `vcl-modernizado` não foi
alterado.

**Prints:** `kai-24-resposta-pedidos.png`; telas `web-12-pedidos` a `web-15-pedido-celular`.

**Revisão:** passou em todos os testes **na primeira entrega** (versão do Kai: commit `c4343f0`). Os 205 pedidos
têm os mesmos totais do VCL. Dois reforços foram feitos depois.

**1. Bug do WebStencils, descoberto pelo Kai.** Ao acrescentar o link "Ver pedidos", a mensagem de erro da alíquota sumiu
da tela de clientes. O Kai percebeu o aviso `WebStencils: Missing "` no console e ligou o problema ao buffer de 4096
bytes do parser (`ParseBufSize`, em `Web.Stencils.pas`).

- **Confirmado:** um programa de teste deslocou um `@if` byte a byte em volta do limite. Em 15 a 19 das 301 posições
  testadas, o conteúdo do `@if` sumiu. `@valor` simples não foi afetado.
- **A correção do Kai não bastava.** Ele trocou as quebras de linha de LF para CRLF. O teste mostra o bug com os dois tipos:
  a troca só tirou o `@if` do ponto ruim, e a próxima edição poderia trazê-lo de volta.
- **Correção adotada:** nenhum template passa de 4096 bytes, contando CRLF. `cliente-form` e `pedido-detalhe` foram divididos
  com `@Import`, e o teste passou a conferir o tamanho de todos.

**2. `Cache-Control: no-store` em todas as páginas.** Só as listas tinham. O cabeçalho foi para `EnviarPagina`, e o teste
confirma que, depois do Sair, o botão Voltar leva ao login.

**Verificação final:** 44 verificações de pedidos e 47 de clientes, cada uma com LF e com CRLF; 34 do Passo 6; 9 de
pedidos e 11 de clientes no Chrome. Nenhuma falha.

**Dúvidas do Kai, respondidas:** cliente inexistente no filtro continua com a lista vazia, sem 404; peça não cadastrada
continua valendo zero, com o aviso de diferença. Nenhum dos dois casos ocorre nos dados do sample.

**Lições:**

1. O prompt acumulou as lições dos passos anteriores, e o resultado veio certo de primeira.
2. Leia o relatório inteiro. O achado mais importante estava numa nota entre parênteses.
3. O diagnóstico da IA pode estar certo e a correção, errada. "Parou de acontecer" não é o mesmo que "está resolvido".

---

## Nota: o erro do BDE pode ser a página de código do Windows

O teste do "antes" concluiu que o Local SQL do BDE não funcionava neste Windows 11. Essa conclusão foi
apressada. A pilha do erro aponta `OsLdOemToAnsi` (conversão OEM/ANSI) em `IDAPI32.DLL`, e esta máquina
está com ACP e OEMCP em **65001** (opção "Beta: usar Unicode UTF-8 para suporte a idiomas em âmbito
mundial"). O BDE é de 2001 e espera páginas de um byte. **Hipótese forte, ainda não confirmada:** para
confirmar, é preciso desligar a opção, reiniciar e testar de novo. O livro não deve afirmar que o BDE
não funciona no Windows 11.
