unit MastApp.Negocio.Pedidos;

interface

uses
  System.SysUtils, FireDAC.Comp.Client, MastApp.Negocio.Clientes;

const
  PEDIDO_SHIP_VIA_PADRAO = 'UPS';
  PEDIDO_TERMS_PADRAO = 'net 30';
  PEDIDO_PAYMENT_METHOD_PADRAO = 'Check';
  PEDIDO_ITEMS_TOTAL_PADRAO = 0;
  PEDIDO_TAX_RATE_PADRAO = 0;
  PEDIDO_FREIGHT_PADRAO = 0;
  PEDIDO_AMOUNT_PAID_PADRAO = 0;

  ITEM_QTY_PADRAO = 1;
  ITEM_DISCOUNT_PADRAO = 0;

function CalcularTotalItem(AQuantidade: Integer; APrecoVenda: Currency;
  ADesconto: Double): Currency;
function CalcularImpostoPedido(ATotalItens: Currency;
  ATaxaImposto: Double): Currency;
function CalcularValorDevidoPedido(ATotalItens: Currency;
  ATaxaImposto: Double; AFrete, AValorPago: Currency): Currency;
procedure ValidarQuantidadeItem(AQuantidade: Integer);
procedure ValidarFretePedido(AFrete: Currency);
procedure ValidarDataVenda(ADataVenda: TDateTime);
function ProximoNumeroPedido(AConexao: TFDConnection): Integer;

implementation

uses
  System.Variants;

function CalcularTotalItem(AQuantidade: Integer; APrecoVenda: Currency;
  ADesconto: Double): Currency;
begin
  Result := AQuantidade * APrecoVenda * (100 - ADesconto) / 100;
end;

function CalcularImpostoPedido(ATotalItens: Currency;
  ATaxaImposto: Double): Currency;
begin
  Result := ATotalItens * (ATaxaImposto / 100);
end;

function CalcularValorDevidoPedido(ATotalItens: Currency;
  ATaxaImposto: Double; AFrete, AValorPago: Currency): Currency;
begin
  Result := ATotalItens + CalcularImpostoPedido(ATotalItens, ATaxaImposto) +
    AFrete - AValorPago;
end;

procedure ValidarQuantidadeItem(AQuantidade: Integer);
begin
  if AQuantidade < 1 then
    raise EMastNegocio.Create('Must specify quantity');
end;

procedure ValidarFretePedido(AFrete: Currency);
begin
  if AFrete < 0 then
    raise EMastNegocio.Create('Freight cannot be less than zero');
end;

procedure ValidarDataVenda(ADataVenda: TDateTime);
begin
  if ADataVenda > Now then
    raise EMastNegocio.Create('Cannot enter a future date');
end;

function ProximoNumeroPedido(AConexao: TFDConnection): Integer;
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
    if AConexao.ExecSQL('UPDATE NEXTORD SET NewKey = NewKey + 1') <> 1 then
      raise EMastNegocio.Create('Tabela NEXTORD sem registro de numeração.');
    Valor := AConexao.ExecSQLScalar('SELECT NewKey FROM NEXTORD');
    if VarIsNull(Valor) or VarIsEmpty(Valor) then
      raise EMastNegocio.Create('Não foi possível obter o próximo número de pedido.');
    Result := Integer(Valor) - 1;
    if IniciouTransacao then
      AConexao.Commit;
  except
    if IniciouTransacao and AConexao.InTransaction then
      AConexao.Rollback;
    raise;
  end;
end;

end.
