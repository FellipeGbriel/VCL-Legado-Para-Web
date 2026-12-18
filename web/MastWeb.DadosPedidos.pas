unit MastWeb.DadosPedidos;

interface

uses
  System.SysUtils, System.Generics.Collections;

const
  CLimiteListagemPedidos = 50;

type
  TFiltroPedidos = record
    Busca: string;
    TemDataInicial: Boolean;
    DataInicial: TDateTime;
    TemDataFinal: Boolean;
    DataFinal: TDateTime;
    TemCliente: Boolean;
    CustNo: Integer;
  end;

  TPedidoResumo = class
  private
    FOrderNo: Integer;
    FSaleDate: string;
    FCustNo: Integer;
    FCliente: string;
    FPaymentMethod: string;
    FItemsTotal: Currency;
    FItemsTotalTexto: string;
    FAmountDue: Currency;
    FAmountDueTexto: string;
  public
    property OrderNo: Integer read FOrderNo write FOrderNo;
    property SaleDate: string read FSaleDate write FSaleDate;
    property CustNo: Integer read FCustNo write FCustNo;
    property Cliente: string read FCliente write FCliente;
    property PaymentMethod: string read FPaymentMethod write FPaymentMethod;
    property ItemsTotal: Currency read FItemsTotal write FItemsTotal;
    property ItemsTotalTexto: string read FItemsTotalTexto write FItemsTotalTexto;
    property AmountDue: Currency read FAmountDue write FAmountDue;
    property AmountDueTexto: string read FAmountDueTexto write FAmountDueTexto;
  end;

  TLinhaTexto = class
  private
    FTexto: string;
  public
    constructor Create(const ATexto: string);
    property Texto: string read FTexto write FTexto;
  end;

  TItemPedidoDetalhe = class
  private
    FItemNo: Integer;
    FPartNo: Integer;
    FDescricao: string;
    FQty: Integer;
    FPreco: Currency;
    FPrecoTexto: string;
    FDescontoTexto: string;
    FTotal: Currency;
    FTotalTexto: string;
  public
    property ItemNo: Integer read FItemNo write FItemNo;
    property PartNo: Integer read FPartNo write FPartNo;
    property Descricao: string read FDescricao write FDescricao;
    property Qty: Integer read FQty write FQty;
    property Preco: Currency read FPreco write FPreco;
    property PrecoTexto: string read FPrecoTexto write FPrecoTexto;
    property DescontoTexto: string read FDescontoTexto write FDescontoTexto;
    property Total: Currency read FTotal write FTotal;
    property TotalTexto: string read FTotalTexto write FTotalTexto;
  end;

  TPedidoDetalhe = class
  private
    FOrderNo: Integer;
    FSaleDate: string;
    FShipDate: string;
    FCustNo: Integer;
    FCliente: string;
    FClienteCadastrado: Boolean;
    FVendedor: string;
    FShipVia: string;
    FTerms: string;
    FPaymentMethod: string;
    FPO: string;
    FEnderecoEntrega: TObjectList<TLinhaTexto>;
    FItens: TObjectList<TItemPedidoDetalhe>;
    FItemsTotal: Currency;
    FItemsTotalTexto: string;
    FTaxRateTexto: string;
    FTaxTotal: Currency;
    FTaxTotalTexto: string;
    FFreight: Currency;
    FFreightTexto: string;
    FAmountPaid: Currency;
    FAmountPaidTexto: string;
    FAmountDue: Currency;
    FAmountDueTexto: string;
    FSomaItensAtuais: Currency;
    FSomaItensAtuaisTexto: string;
    FTemDiferencaTotal: Boolean;
    function GetTemEnderecoEntrega: Boolean;
    function GetSemItens: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    property OrderNo: Integer read FOrderNo write FOrderNo;
    property SaleDate: string read FSaleDate write FSaleDate;
    property ShipDate: string read FShipDate write FShipDate;
    property CustNo: Integer read FCustNo write FCustNo;
    property Cliente: string read FCliente write FCliente;
    property ClienteCadastrado: Boolean read FClienteCadastrado write FClienteCadastrado;
    property Vendedor: string read FVendedor write FVendedor;
    property ShipVia: string read FShipVia write FShipVia;
    property Terms: string read FTerms write FTerms;
    property PaymentMethod: string read FPaymentMethod write FPaymentMethod;
    property PO: string read FPO write FPO;
    property EnderecoEntrega: TObjectList<TLinhaTexto> read FEnderecoEntrega;
    property TemEnderecoEntrega: Boolean read GetTemEnderecoEntrega;
    property Itens: TObjectList<TItemPedidoDetalhe> read FItens;
    property SemItens: Boolean read GetSemItens;
    property ItemsTotal: Currency read FItemsTotal write FItemsTotal;
    property ItemsTotalTexto: string read FItemsTotalTexto write FItemsTotalTexto;
    property TaxRateTexto: string read FTaxRateTexto write FTaxRateTexto;
    property TaxTotal: Currency read FTaxTotal write FTaxTotal;
    property TaxTotalTexto: string read FTaxTotalTexto write FTaxTotalTexto;
    property Freight: Currency read FFreight write FFreight;
    property FreightTexto: string read FFreightTexto write FFreightTexto;
    property AmountPaid: Currency read FAmountPaid write FAmountPaid;
    property AmountPaidTexto: string read FAmountPaidTexto write FAmountPaidTexto;
    property AmountDue: Currency read FAmountDue write FAmountDue;
    property AmountDueTexto: string read FAmountDueTexto write FAmountDueTexto;
    property SomaItensAtuais: Currency read FSomaItensAtuais write FSomaItensAtuais;
    property SomaItensAtuaisTexto: string read FSomaItensAtuaisTexto write FSomaItensAtuaisTexto;
    property TemDiferencaTotal: Boolean read FTemDiferencaTotal write FTemDiferencaTotal;
  end;

function ListarPedidos(const AFiltro: TFiltroPedidos;
  out ATemMais: Boolean): TObjectList<TPedidoResumo>;
function ObterNomeClienteFiltro(ACustNo: Integer): string;
function ObterPedidoDetalhe(AOrderNo: Integer): TPedidoDetalhe;

implementation

uses
  System.Classes, Data.DB, FireDAC.Comp.Client, FireDAC.Stan.Param,
  MastApp.Negocio.Pedidos, MastWeb.Dados;

function FormatarDataIso(AData: TDateTime): string;
var
  LFmt: TFormatSettings;
begin
  LFmt := TFormatSettings.Invariant;
  LFmt.DateSeparator := '-';
  Result := FormatDateTime('yyyy-mm-dd', AData, LFmt);
end;

function LerMoedaCampo(ACampo: TField): Currency;
begin
  if (ACampo = nil) or ACampo.IsNull then
    Result := 0
  else
    Result := ACampo.AsCurrency;
end;

function LerFloatCampo(ACampo: TField): Double;
begin
  if (ACampo = nil) or ACampo.IsNull then
    Result := 0
  else
    Result := ACampo.AsFloat;
end;

function FormatarNomeCliente(ACustNo: Integer; ACustEncontrado: Boolean;
  const ACompany: string): string;
begin
  if ACustEncontrado then
    Result := ACompany
  else
    Result := Format('Cliente não cadastrado (%d)', [ACustNo]);
end;

function FormatarNomeVendedor(AEmpNo: Integer; AEmpEncontrado: Boolean;
  const ALastName, AFirstName: string): string;
begin
  if AEmpEncontrado then
    Result := Format('%s, %s', [ALastName, AFirstName])
  else
    Result := Format('Vendedor não cadastrado (%d)', [AEmpNo]);
end;

function FormatarDescricaoPeca(APartNo: Integer; APecaEncontrada: Boolean;
  const ADescricao: string): string;
begin
  if APecaEncontrada then
    Result := ADescricao
  else
    Result := Format('Peça não cadastrada (%d)', [APartNo]);
end;

procedure AdicionarLinhaSePreenchida(ALista: TObjectList<TLinhaTexto>;
  const ATexto: string);
var
  LLimpo: string;
begin
  LLimpo := ATexto.Trim;
  if not LLimpo.IsEmpty then
    ALista.Add(TLinhaTexto.Create(LLimpo));
end;

function MontarLinhaCidadeEstadoCep(const ACity, AState, AZip: string): string;
var
  LCity, LState, LZip: string;
  LParteUfCep: string;
begin
  LCity := ACity.Trim;
  LState := AState.Trim;
  LZip := AZip.Trim;

  if (not LState.IsEmpty) and (not LZip.IsEmpty) then
    LParteUfCep := LState + ' ' + LZip
  else if not LState.IsEmpty then
    LParteUfCep := LState
  else
    LParteUfCep := LZip;

  if (not LCity.IsEmpty) and (not LParteUfCep.IsEmpty) then
    Result := LCity + ', ' + LParteUfCep
  else if not LCity.IsEmpty then
    Result := LCity
  else
    Result := LParteUfCep;
end;

{ TLinhaTexto }

constructor TLinhaTexto.Create(const ATexto: string);
begin
  inherited Create;
  FTexto := ATexto;
end;

{ TPedidoDetalhe }

constructor TPedidoDetalhe.Create;
begin
  inherited Create;
  FEnderecoEntrega := TObjectList<TLinhaTexto>.Create(True);
  FItens := TObjectList<TItemPedidoDetalhe>.Create(True);
end;

destructor TPedidoDetalhe.Destroy;
begin
  FItens.Free;
  FEnderecoEntrega.Free;
  inherited Destroy;
end;

function TPedidoDetalhe.GetTemEnderecoEntrega: Boolean;
begin
  Result := FEnderecoEntrega.Count > 0;
end;

function TPedidoDetalhe.GetSemItens: Boolean;
begin
  Result := FItens.Count = 0;
end;

function ListarPedidos(const AFiltro: TFiltroPedidos;
  out ATemMais: Boolean): TObjectList<TPedidoResumo>;
var
  LConn: TFDConnection;
  LQuery: TFDQuery;
  LCondicoes: TStringList;
  LBusca: string;
  LOrderNo: Integer;
  LEhNumero: Boolean;
  LSQL: string;
  I: Integer;
  LItem: TPedidoResumo;
  LItemsTotal: Currency;
  LTaxRate: Double;
  LFreight: Currency;
  LAmountPaid: Currency;
  LAmountDue: Currency;
begin
  ATemMais := False;
  Result := TObjectList<TPedidoResumo>.Create(True);
  try
    LConn := CriarConexao;
    try
      LQuery := TFDQuery.Create(nil);
      LCondicoes := TStringList.Create;
      try
        LQuery.Connection := LConn;

        LBusca := AFiltro.Busca.Trim;
        LEhNumero := (not LBusca.IsEmpty) and TryStrToInt(LBusca, LOrderNo);

        if AFiltro.TemCliente then
          LCondicoes.Add('o.CustNo = :CustNo');
        if AFiltro.TemDataInicial then
          LCondicoes.Add('date(o.SaleDate) >= :DataInicial');
        if AFiltro.TemDataFinal then
          LCondicoes.Add('date(o.SaleDate) <= :DataFinal');
        if not LBusca.IsEmpty then
        begin
          if LEhNumero then
            LCondicoes.Add('(c.Company LIKE :Padrao ESCAPE ''\'' OR o.OrderNo = :OrderNo)')
          else
            LCondicoes.Add('c.Company LIKE :Padrao ESCAPE ''\''');
        end;

        LSQL :=
          'SELECT o.OrderNo, o.SaleDate, o.CustNo, ' +
          '       c.CustNo AS CustFound, c.Company, ' +
          '       o.PaymentMethod, o.ItemsTotal, o.TaxRate, o.Freight, o.AmountPaid ' +
          'FROM ORDERS o ' +
          'LEFT JOIN CUSTOMER c ON c.CustNo = o.CustNo ';

        if LCondicoes.Count > 0 then
        begin
          LSQL := LSQL + 'WHERE ' + LCondicoes[0];
          for I := 1 to LCondicoes.Count - 1 do
            LSQL := LSQL + ' AND ' + LCondicoes[I];
          LSQL := LSQL + ' ';
        end;

        LSQL := LSQL +
          'ORDER BY date(o.SaleDate) DESC, o.OrderNo DESC ' +
          'LIMIT :Limite';

        LQuery.SQL.Text := LSQL;

        if AFiltro.TemCliente then
          LQuery.ParamByName('CustNo').AsInteger := AFiltro.CustNo;
        if AFiltro.TemDataInicial then
          LQuery.ParamByName('DataInicial').AsString := FormatarDataIso(AFiltro.DataInicial);
        if AFiltro.TemDataFinal then
          LQuery.ParamByName('DataFinal').AsString := FormatarDataIso(AFiltro.DataFinal);
        if not LBusca.IsEmpty then
        begin
          LQuery.ParamByName('Padrao').AsString := '%' + EscaparLike(LBusca) + '%';
          if LEhNumero then
            LQuery.ParamByName('OrderNo').AsInteger := LOrderNo;
        end;
        LQuery.ParamByName('Limite').AsInteger := CLimiteListagemPedidos + 1;

        LQuery.Open;
        while not LQuery.Eof do
        begin
          if Result.Count >= CLimiteListagemPedidos then
          begin
            ATemMais := True;
            Break;
          end;

          LItemsTotal := LerMoedaCampo(LQuery.FieldByName('ItemsTotal'));
          LTaxRate := LerFloatCampo(LQuery.FieldByName('TaxRate'));
          LFreight := LerMoedaCampo(LQuery.FieldByName('Freight'));
          LAmountPaid := LerMoedaCampo(LQuery.FieldByName('AmountPaid'));
          LAmountDue := CalcularValorDevidoPedido(LItemsTotal, LTaxRate,
            LFreight, LAmountPaid);

          LItem := TPedidoResumo.Create;
          LItem.OrderNo := LQuery.FieldByName('OrderNo').AsInteger;
          LItem.SaleDate := FormatarDataCampo(LQuery.FieldByName('SaleDate'));
          LItem.CustNo := LQuery.FieldByName('CustNo').AsInteger;
          LItem.Cliente := FormatarNomeCliente(LItem.CustNo,
            not LQuery.FieldByName('CustFound').IsNull,
            LQuery.FieldByName('Company').AsString);
          LItem.PaymentMethod := LQuery.FieldByName('PaymentMethod').AsString;
          LItem.ItemsTotal := LItemsTotal;
          LItem.ItemsTotalTexto := FormatarMoeda(LItemsTotal);
          LItem.AmountDue := LAmountDue;
          LItem.AmountDueTexto := FormatarMoeda(LAmountDue);
          Result.Add(LItem);
          LQuery.Next;
        end;
      finally
        LCondicoes.Free;
        LQuery.Free;
      end;
    finally
      LConn.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

function ObterNomeClienteFiltro(ACustNo: Integer): string;
var
  LConn: TFDConnection;
  LQuery: TFDQuery;
begin
  LConn := CriarConexao;
  try
    LQuery := TFDQuery.Create(nil);
    try
      LQuery.Connection := LConn;
      LQuery.SQL.Text := 'SELECT Company FROM CUSTOMER WHERE CustNo = :CustNo';
      LQuery.ParamByName('CustNo').AsInteger := ACustNo;
      LQuery.Open;
      if LQuery.Eof then
        Result := Format('Cliente não cadastrado (%d)', [ACustNo])
      else
        Result := LQuery.FieldByName('Company').AsString;
    finally
      LQuery.Free;
    end;
  finally
    LConn.Free;
  end;
end;

function ObterPedidoDetalhe(AOrderNo: Integer): TPedidoDetalhe;
var
  LConn: TFDConnection;
  LQuery: TFDQuery;
  LItemsTotal: Currency;
  LTaxRate: Double;
  LTaxTotal: Currency;
  LFreight: Currency;
  LAmountPaid: Currency;
  LAmountDue: Currency;
  LSomaItens: Currency;
  LItem: TItemPedidoDetalhe;
  LPartNo: Integer;
  LQty: Integer;
  LPreco: Currency;
  LDesconto: Double;
  LTotalItem: Currency;
begin
  LConn := CriarConexao;
  try
    LQuery := TFDQuery.Create(nil);
    try
      LQuery.Connection := LConn;
      LQuery.SQL.Text :=
        'SELECT o.OrderNo, o.CustNo, o.SaleDate, o.ShipDate, o.EmpNo, ' +
        '       o.ShipToContact, o.ShipToAddr1, o.ShipToAddr2, o.ShipToCity, ' +
        '       o.ShipToState, o.ShipToZip, o.ShipToCountry, o.ShipToPhone, ' +
        '       o.ShipVIA, o.PO, o.Terms, o.PaymentMethod, ' +
        '       o.ItemsTotal, o.TaxRate, o.Freight, o.AmountPaid, ' +
        '       c.CustNo AS CustFound, c.Company, ' +
        '       e.EmpNo AS EmpFound, e.LastName, e.FirstName ' +
        'FROM ORDERS o ' +
        'LEFT JOIN CUSTOMER c ON c.CustNo = o.CustNo ' +
        'LEFT JOIN EMPLOYEE e ON e.EmpNo = o.EmpNo ' +
        'WHERE o.OrderNo = :OrderNo';
      LQuery.ParamByName('OrderNo').AsInteger := AOrderNo;
      LQuery.Open;

      if LQuery.Eof then
        Exit(nil);

      Result := TPedidoDetalhe.Create;
      try
        Result.OrderNo := LQuery.FieldByName('OrderNo').AsInteger;
        Result.SaleDate := FormatarDataCampo(LQuery.FieldByName('SaleDate'));
        Result.ShipDate := FormatarDataCampo(LQuery.FieldByName('ShipDate'));
        Result.CustNo := LQuery.FieldByName('CustNo').AsInteger;
        Result.ClienteCadastrado := not LQuery.FieldByName('CustFound').IsNull;
        Result.Cliente := FormatarNomeCliente(Result.CustNo,
          Result.ClienteCadastrado, LQuery.FieldByName('Company').AsString);
        Result.Vendedor := FormatarNomeVendedor(
          LQuery.FieldByName('EmpNo').AsInteger,
          not LQuery.FieldByName('EmpFound').IsNull,
          LQuery.FieldByName('LastName').AsString,
          LQuery.FieldByName('FirstName').AsString);
        Result.ShipVia := LQuery.FieldByName('ShipVIA').AsString;
        Result.Terms := LQuery.FieldByName('Terms').AsString;
        Result.PaymentMethod := LQuery.FieldByName('PaymentMethod').AsString;
        Result.PO := LQuery.FieldByName('PO').AsString;

        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          LQuery.FieldByName('ShipToContact').AsString);
        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          LQuery.FieldByName('ShipToAddr1').AsString);
        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          LQuery.FieldByName('ShipToAddr2').AsString);
        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          MontarLinhaCidadeEstadoCep(
            LQuery.FieldByName('ShipToCity').AsString,
            LQuery.FieldByName('ShipToState').AsString,
            LQuery.FieldByName('ShipToZip').AsString));
        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          LQuery.FieldByName('ShipToCountry').AsString);
        AdicionarLinhaSePreenchida(Result.EnderecoEntrega,
          LQuery.FieldByName('ShipToPhone').AsString);

        LItemsTotal := LerMoedaCampo(LQuery.FieldByName('ItemsTotal'));
        LTaxRate := LerFloatCampo(LQuery.FieldByName('TaxRate'));
        LFreight := LerMoedaCampo(LQuery.FieldByName('Freight'));
        LAmountPaid := LerMoedaCampo(LQuery.FieldByName('AmountPaid'));
        LTaxTotal := CalcularImpostoPedido(LItemsTotal, LTaxRate);
        LAmountDue := CalcularValorDevidoPedido(LItemsTotal, LTaxRate,
          LFreight, LAmountPaid);

        Result.ItemsTotal := LItemsTotal;
        Result.ItemsTotalTexto := FormatarMoeda(LItemsTotal);
        Result.TaxRateTexto := FormatarPercentual(LTaxRate);
        Result.TaxTotal := LTaxTotal;
        Result.TaxTotalTexto := FormatarMoeda(LTaxTotal);
        Result.Freight := LFreight;
        Result.FreightTexto := FormatarMoeda(LFreight);
        Result.AmountPaid := LAmountPaid;
        Result.AmountPaidTexto := FormatarMoeda(LAmountPaid);
        Result.AmountDue := LAmountDue;
        Result.AmountDueTexto := FormatarMoeda(LAmountDue);

        LQuery.Close;
        LQuery.SQL.Text :=
          'SELECT i.ItemNo, i.PartNo, i.Qty, i.Discount, ' +
          '       p.PartNo AS PartFound, p.Description, p.ListPrice ' +
          'FROM ITEMS i ' +
          'LEFT JOIN PARTS p ON p.PartNo = i.PartNo ' +
          'WHERE i.OrderNo = :OrderNo ' +
          'ORDER BY i.ItemNo ASC';
        LQuery.ParamByName('OrderNo').AsInteger := AOrderNo;
        LQuery.Open;

        LSomaItens := 0;
        while not LQuery.Eof do
        begin
          LPartNo := LQuery.FieldByName('PartNo').AsInteger;
          LQty := LQuery.FieldByName('Qty').AsInteger;
          LDesconto := LerFloatCampo(LQuery.FieldByName('Discount'));
          if LQuery.FieldByName('PartFound').IsNull then
            LPreco := 0
          else
            LPreco := LerMoedaCampo(LQuery.FieldByName('ListPrice'));
          LTotalItem := CalcularTotalItem(LQty, LPreco, LDesconto);
          LSomaItens := LSomaItens + LTotalItem;

          LItem := TItemPedidoDetalhe.Create;
          LItem.ItemNo := LQuery.FieldByName('ItemNo').AsInteger;
          LItem.PartNo := LPartNo;
          LItem.Descricao := FormatarDescricaoPeca(LPartNo,
            not LQuery.FieldByName('PartFound').IsNull,
            LQuery.FieldByName('Description').AsString);
          LItem.Qty := LQty;
          LItem.Preco := LPreco;
          LItem.PrecoTexto := FormatarMoeda(LPreco);
          LItem.DescontoTexto := FormatarPercentual(LDesconto);
          LItem.Total := LTotalItem;
          LItem.TotalTexto := FormatarMoeda(LTotalItem);
          Result.Itens.Add(LItem);
          LQuery.Next;
        end;

        Result.SomaItensAtuais := LSomaItens;
        Result.SomaItensAtuaisTexto := FormatarMoeda(LSomaItens);
        Result.TemDiferencaTotal := LSomaItens <> LItemsTotal;
      except
        Result.Free;
        raise;
      end;
    finally
      LQuery.Free;
    end;
  finally
    LConn.Free;
  end;
end;

end.
