# MastApp: de sistema VCL legado a VCL + web

Projeto de exemplo que acrescenta um front web a um sistema Delphi que já existe, **sem reescrevê-lo**. O ponto de partida
é o MastApp, sample oficial da Embarcadero feito com BDE e Paradox. As alterações foram feitas com o Kai, o agente de
IA do RAD Studio, e revisadas passo a passo.

## Pastas

| Pasta | Conteúdo |
|---|---|
| `original\` | O sample como foi publicado, sem alterações. Origem e licença em [ORIGEM.md](original/ORIGEM.md) |
| `vcl-modernizado\` | O mesmo sistema com FireDAC e SQLite, e as regras de negócio separadas em `negocio\` |
| `web\` | Servidor WebBroker com WebStencils e HTMX, que usa as mesmas units de `vcl-modernizado\negocio\` |
| `dados\` | Banco SQLite usado pelo VCL e pela web |
| `migrador\` | Programa que copiou as tabelas Paradox para o SQLite. Só é preciso para refazer a migração, e exige o BDE |
| `notas-kai.md` | Cada passo com o Kai: prompt, resposta, revisão, correções e lições |

## Requisitos

- RAD Studio ou Delphi 13 Florence. O projeto foi feito no 13.2.
- O BDE **não** é necessário para o `vcl-modernizado` nem para o `web`.

## Compilar e executar o VCL

1. Abra `vcl-modernizado\mastapp.dproj` no RAD Studio, na plataforma Win32.
2. Compile e execute.

O programa procura o banco em `..\dados\mastapp.db`, a partir da pasta do executável.

## Compilar e executar o servidor web

1. Abra `web\mastweb.dproj` no RAD Studio, na plataforma Win32, e compile. O executável é gerado em `web\`.
2. Abra o PowerShell na pasta do projeto, defina o usuário e a senha de acesso e inicie o servidor:

   ```powershell
   $env:MASTWEB_USUARIO = "seu-usuario"
   $env:MASTWEB_SENHA = "sua-senha"
   .\web\mastweb.exe
   ```

3. Abra <http://127.0.0.1:8080> no navegador.
4. Para encerrar, pressione Enter na janela do servidor.

| Variável de ambiente | Uso |
|---|---|
| `MASTWEB_USUARIO`, `MASTWEB_SENHA` | Obrigatórias. Sem elas, o servidor não inicia |
| `MASTWEB_PORTA` | Opcional. O padrão é 8080 |

O servidor atende só a própria máquina (`127.0.0.1`) e não usa HTTPS. Ele serve para desenvolvimento e estudo, não para
publicação direta.

**Se a compilação não conseguir gravar o executável**, o `mastweb.exe` ainda está aberto. Encerre-o e compile de novo.

## O que há na web

| Tela | Endereço |
|---|---|
| Clientes: busca, edição e inclusão | `/clientes` |
| Pedidos: busca, período e cliente | `/pedidos` |
| Detalhe do pedido, com itens e totais | `/pedidos/ver?id=1004` |

A inclusão de pedidos continua só no VCL.

## Ao editar os templates

Mantenha cada arquivo de `web\templates\` **abaixo de 4096 bytes** e divida os maiores com `@Import`. No RAD Studio 13.2,
um bloco `@if` que cai perto desse limite pode sumir da página, sem mensagem de erro no navegador.

## Licenças

- **MastApp:** Copyright (c) Embarcadero Technologies, Inc. O uso é restrito a licenciados de ferramentas de
  desenvolvimento da Embarcadero. Os avisos originais foram mantidos nos fontes; veja [ORIGEM.md](original/ORIGEM.md).
- **HTMX 2.0.11:** licença Zero-Clause BSD.
