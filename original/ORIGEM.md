# Origem do sample original (MastApp)

Esta pasta guarda o sample **MastApp ("Marine Adventures Order Entry")**, versão BDE, **sem nenhuma
alteração no código**. Ele é o "antes" do projeto.

## De onde veio

| Item | Origem |
|---|---|
| Código (`MastApp\*.pas`, `*.dfm`, `mastapp.dpr`, `.dproj`, `.res`, ajuda `.hlp/.rtf/.hpj`, `migrate.bat`) | RAD Studio 13.2 Florence, instalado em `C:\Users\Public\Documents\Embarcadero\Studio\37.0\Samples\Object Pascal\Database\FireDAC\Tool\reFind\BDE2FDMigration\Demo` |
| `FireDAC_Migrate_BDE.txt` (regras do reFind para BDE → FireDAC) | Mesma pasta, um nível acima (`BDE2FDMigration`) |
| Dados (`MastApp\DATA\`): tabelas Paradox `customer`, `orders`, `items`, `parts`, `vendors`, `employee`, `nextcust`, `nextord`, `nextitem` e `MASTSQL.GDB` | `C:\Users\Public\Documents\Embarcadero\Studio\37.0\Samples\Data` (cópia sem alterações) |
| Mesmo código no GitHub oficial | <https://github.com/Embarcadero/RADStudio13Demos>, pasta `Object Pascal/Database/FireDAC/Tool/reFind/BDE2FDMigration/Demo` (commit `6cc3803`, 03/09/2026) |

A pasta `DATA` fica dentro de `MastApp` porque o próprio código procura os dados em `..\..\DATA` a partir
do executável (`MastApp\Win32\Debug\`), em `TMastData.DataDirectory`.

## Licença

Texto do cabeçalho de cada arquivo-fonte (mantido sem alteração):

```
This software is Copyright (c) 2015 Embarcadero Technologies, Inc.
You may only use this software if you are an authorized licensee
of an Embarcadero developer tools product.
This software is considered a Redistributable as defined under
the software license agreement that comes with the Embarcadero Products
and is subject to that software license agreement.
```

README do repositório oficial `RADStudio13Demos`:

> This software is Copyright 2025 Embarcadero Technologies, Inc. You may only use this software if you are an
> authorized licensee of an Embarcadero developer tools product. This software is considered a Redistributable
> as defined in the software license agreement that comes with the Embarcadero Products and is governed by the
> terms of such software license agreement (https://www.embarcadero.com/products/rad-studio/rad-studio-eula).

## Como compilar

Abra `MastApp\mastapp.dproj` no RAD Studio 13 (Win32). Pela linha de comando, o `dcc32` precisa dos
namespaces `Vcl.Samples` e `Bde`; sem `Vcl.Samples`, o resultado é `F2613 Unit 'Calendar' not found`.

## Como executar

É preciso ter o **BDE** instalado e configurado, com o alias `DBDEMOS` apontando para `MastApp\DATA`.
