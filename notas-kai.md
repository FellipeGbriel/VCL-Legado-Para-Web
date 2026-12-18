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
  10.667 valores, 2 diferenças. No pedido 1183, `ShipToPhone` e `PO` eram texto vazio (`''`) no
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

**Resposta do Kai:** (pendente)

**Revisão:** (pendente)
