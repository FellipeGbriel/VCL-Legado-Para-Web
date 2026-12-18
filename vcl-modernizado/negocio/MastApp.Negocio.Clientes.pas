unit MastApp.Negocio.Clientes;

interface

uses
  System.SysUtils, FireDAC.Comp.Client;

type
  EMastNegocio = class(Exception);

function ProximoNumeroCliente(AConexao: TFDConnection): Integer;
function DeveAtualizarUltimaFatura(AUltimaFaturaAtual,
  ADataEnvioPedido: TDateTime): Boolean;
procedure ValidarPeriodoDatas(ADataInicial, ADataFinal: TDateTime);

implementation

uses
  System.Variants;

function ProximoNumeroCliente(AConexao: TFDConnection): Integer;
var
  IniciouTransacao: Boolean;
  Valor: Variant;
begin
  if AConexao = nil then
    raise EMastNegocio.Create('Conexão com o banco de dados não informada.');
  IniciouTransacao := not AConexao.InTransaction;
  if IniciouTransacao then
    AConexao.StartTransaction;
  try
    if AConexao.ExecSQL('UPDATE NEXTCUST SET NewCust = NewCust + 1') <> 1 then
      raise EMastNegocio.Create('Tabela NEXTCUST sem registro de numeração.');
    Valor := AConexao.ExecSQLScalar('SELECT NewCust FROM NEXTCUST');
    if VarIsNull(Valor) or VarIsEmpty(Valor) then
      raise EMastNegocio.Create('Não foi possível obter o próximo número de cliente.');
    Result := Integer(Valor) - 1;
    if IniciouTransacao then
      AConexao.Commit;
  except
    if IniciouTransacao and AConexao.InTransaction then
      AConexao.Rollback;
    raise;
  end;
end;

function DeveAtualizarUltimaFatura(AUltimaFaturaAtual,
  ADataEnvioPedido: TDateTime): Boolean;
begin
  Result := AUltimaFaturaAtual < ADataEnvioPedido;
end;

procedure ValidarPeriodoDatas(ADataInicial, ADataFinal: TDateTime);
begin
  if (ADataFinal <> 0) and (ADataFinal < ADataInicial) then
    raise EMastNegocio.Create('"TO" date cannot be less than "FROM" date');
end;

end.
