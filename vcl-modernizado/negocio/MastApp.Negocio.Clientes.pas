unit MastApp.Negocio.Clientes;

interface

uses
  System.SysUtils, FireDAC.Comp.Client;

const
  CTamMaxCompany = 30;
  CTamMaxAddr1 = 30;
  CTamMaxAddr2 = 30;
  CTamMaxCity = 15;
  CTamMaxState = 20;
  CTamMaxZip = 10;
  CTamMaxCountry = 20;
  CTamMaxPhone = 15;
  CTamMaxFax = 15;
  CTamMaxContact = 20;

type
  EMastNegocio = class(Exception);

  TDadosCliente = record
    Company: string;
    Addr1: string;
    Addr2: string;
    City: string;
    State: string;
    Zip: string;
    Country: string;
    Phone: string;
    FAX: string;
    TaxRate: string;
    Contact: string;
  end;

  TErroCampoCliente = record
    Campo: string;
    Mensagem: string;
  end;

  TErrosCliente = TArray<TErroCampoCliente>;

function ProximoNumeroCliente(AConexao: TFDConnection): Integer;
function DeveAtualizarUltimaFatura(AUltimaFaturaAtual,
  ADataEnvioPedido: TDateTime): Boolean;
procedure ValidarPeriodoDatas(ADataInicial, ADataFinal: TDateTime);
function ValidarDadosCliente(const ADados: TDadosCliente;
  out ATaxRate: Double): TErrosCliente;

implementation

uses
  System.Character, System.Math, System.Variants;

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

procedure AdicionarErro(var AErros: TErrosCliente;
  const ACampo, AMensagem: string);
var
  LIndice: Integer;
begin
  LIndice := Length(AErros);
  SetLength(AErros, LIndice + 1);
  AErros[LIndice].Campo := ACampo;
  AErros[LIndice].Mensagem := AMensagem;
end;

function ContemCaractereControle(const ATexto: string): Boolean;
var
  LCh: Char;
begin
  for LCh in ATexto do
    if LCh.IsControl then
      Exit(True);
  Result := False;
end;

function RepresentavelEmAnsi(const ATexto: string; out ABytesAnsi: TBytes): Boolean;
begin
  ABytesAnsi := TEncoding.ANSI.GetBytes(ATexto);
  Result := TEncoding.ANSI.GetString(ABytesAnsi) = ATexto;
end;

procedure ValidarCampoTexto(const ACampo, ARotulo, AValor: string;
  ATamMax: Integer; AObrigatorio: Boolean; var AErros: TErrosCliente);
var
  LBytes: TBytes;
begin
  if ContemCaractereControle(AValor) then
  begin
    AdicionarErro(AErros, ACampo,
      Format('%s não pode conter caracteres de controle ou quebras de linha.', [ARotulo]));
    Exit;
  end;

  if AObrigatorio and AValor.Trim.IsEmpty then
  begin
    AdicionarErro(AErros, ACampo, Format('Preencha o campo %s.', [ARotulo]));
    Exit;
  end;

  if AValor.IsEmpty then
    Exit;

  if not RepresentavelEmAnsi(AValor, LBytes) then
  begin
    AdicionarErro(AErros, ACampo,
      Format('%s contém caracteres não suportados pela página de código do sistema.', [ARotulo]));
    Exit;
  end;

  if Length(LBytes) > ATamMax then
    AdicionarErro(AErros, ACampo,
      Format('%s passa do limite de %d caracteres. Letras acentuadas podem contar como duas.', [ARotulo, ATamMax]));
end;

procedure ValidarTaxRate(const ATexto: string; out AValor: Double;
  var AErros: TErrosCliente);
var
  LTexto: string;
  LNormalizado: string;
  LInicio: Integer;
  I: Integer;
  LCh: Char;
  LSeparadores: Integer;
  LDigitosAntes: Integer;
  LDigitosDepois: Integer;
  LParsed: Double;
begin
  AValor := 0;

  if ContemCaractereControle(ATexto) then
  begin
    AdicionarErro(AErros, 'taxrate',
      'Alíquota de imposto não pode conter caracteres de controle.');
    Exit;
  end;

  LTexto := ATexto.Trim;
  if LTexto.IsEmpty then
    Exit;

  LInicio := 1;
  LNormalizado := '';
  if LTexto[1] = '-' then
  begin
    LNormalizado := '-';
    LInicio := 2;
  end;

  LSeparadores := 0;
  LDigitosAntes := 0;
  LDigitosDepois := 0;

  for I := LInicio to Length(LTexto) do
  begin
    LCh := LTexto[I];
    if CharInSet(LCh, ['0'..'9']) then
    begin
      if LSeparadores = 0 then
        Inc(LDigitosAntes)
      else
        Inc(LDigitosDepois);
      LNormalizado := LNormalizado + LCh;
    end
    else if (LCh = '.') or (LCh = ',') then
    begin
      Inc(LSeparadores);
      if LSeparadores > 1 then
      begin
        AdicionarErro(AErros, 'taxrate',
          'Alíquota de imposto inválida. Use apenas números e um separador decimal, sem separador de milhar.');
        Exit;
      end;
      LNormalizado := LNormalizado + '.';
    end
    else
    begin
      AdicionarErro(AErros, 'taxrate',
        'Alíquota de imposto inválida. Informe um número entre 0 e 100.');
      Exit;
    end;
  end;

  if (LDigitosAntes = 0) or ((LSeparadores = 1) and (LDigitosDepois = 0)) then
  begin
    AdicionarErro(AErros, 'taxrate',
      'Alíquota de imposto inválida. Informe um número entre 0 e 100.');
    Exit;
  end;

  if not TryStrToFloat(LNormalizado, LParsed, TFormatSettings.Invariant) or
     IsNan(LParsed) or IsInfinite(LParsed) then
  begin
    AdicionarErro(AErros, 'taxrate',
      'Alíquota de imposto inválida. Informe um número entre 0 e 100.');
    Exit;
  end;

  if (LParsed < 0) or (LParsed > 100) then
  begin
    AdicionarErro(AErros, 'taxrate',
      'Alíquota de imposto deve estar entre 0 e 100.');
    Exit;
  end;

  AValor := LParsed;
end;

function ValidarDadosCliente(const ADados: TDadosCliente;
  out ATaxRate: Double): TErrosCliente;
begin
  Result := nil;
  ATaxRate := 0;

  ValidarCampoTexto('company', 'Empresa', ADados.Company, CTamMaxCompany, True, Result);
  ValidarCampoTexto('addr1', 'Endereço', ADados.Addr1, CTamMaxAddr1, False, Result);
  ValidarCampoTexto('addr2', 'Complemento', ADados.Addr2, CTamMaxAddr2, False, Result);
  ValidarCampoTexto('city', 'Cidade', ADados.City, CTamMaxCity, False, Result);
  ValidarCampoTexto('state', 'Estado', ADados.State, CTamMaxState, False, Result);
  ValidarCampoTexto('zip', 'CEP', ADados.Zip, CTamMaxZip, False, Result);
  ValidarCampoTexto('country', 'País', ADados.Country, CTamMaxCountry, False, Result);
  ValidarCampoTexto('phone', 'Telefone', ADados.Phone, CTamMaxPhone, False, Result);
  ValidarCampoTexto('fax', 'Fax', ADados.FAX, CTamMaxFax, False, Result);
  ValidarTaxRate(ADados.TaxRate, ATaxRate, Result);
  ValidarCampoTexto('contact', 'Contato', ADados.Contact, CTamMaxContact, False, Result);
end;

end.
