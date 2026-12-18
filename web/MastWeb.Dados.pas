unit MastWeb.Dados;

interface

uses
  System.SysUtils, System.Generics.Collections, Data.DB, FireDAC.Comp.Client,
  MastApp.Negocio.Clientes;

const
  CLimiteListagemClientes = 50;

type
  TClienteResumo = class
  private
    FCustNo: Integer;
    FCompany: string;
    FCity: string;
    FCountry: string;
    FPhone: string;
    FLastInvoiceDate: string;
  public
    property CustNo: Integer read FCustNo write FCustNo;
    property Company: string read FCompany write FCompany;
    property City: string read FCity write FCity;
    property Country: string read FCountry write FCountry;
    property Phone: string read FPhone write FPhone;
    property LastInvoiceDate: string read FLastInvoiceDate write FLastInvoiceDate;
  end;

function CriarConexao: TFDConnection;
function EscaparLike(const ATexto: string): string;
function FormatarDataBR(AData: TDateTime): string;
function FormatarDataCampo(ACampo: TField): string;
function FormatarMoeda(AValor: Currency): string;
function FormatarPercentual(AValor: Double): string;
function ListarClientes(const ABusca: string;
  out ATemMais: Boolean): TObjectList<TClienteResumo>;
function ObterCliente(ACustNo: Integer; out ADados: TDadosCliente;
  out AUltimaFatura: string): Boolean;
function InserirCliente(const ADados: TDadosCliente; out ACustNo: Integer;
  out AErros: TErrosCliente): Boolean;
function AtualizarCliente(ACustNo: Integer; const ADados: TDadosCliente;
  out AErros: TErrosCliente; out AEncontrado: Boolean;
  out AUltimaFatura: string): Boolean;
function FormatarTaxRate(AValor: Double): string;

implementation

uses
  System.IOUtils,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Error, FireDAC.UI.Intf,
  FireDAC.Phys.Intf, FireDAC.Stan.Def, FireDAC.Stan.Pool, FireDAC.Stan.Async,
  FireDAC.Stan.ExprFuncs, FireDAC.Phys, FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteDef, FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.ConsoleUI.Wait, FireDAC.Stan.Param, FireDAC.DatS,
  FireDAC.DApt.Intf, FireDAC.DApt, FireDAC.Comp.DataSet;

function CaminhoBancoDados: string;
begin
  Result := TPath.GetFullPath(
    TPath.Combine(ExtractFilePath(ParamStr(0)), '..\dados\mastapp.db'));
end;

function CriarConexao: TFDConnection;
var
  LCaminho: string;
begin
  LCaminho := CaminhoBancoDados;
  if not TFile.Exists(LCaminho) then
    raise Exception.CreateFmt('Banco de dados não encontrado em "%s".', [LCaminho]);

  Result := TFDConnection.Create(nil);
  try
    Result.DriverName := 'SQLite';
    Result.LoginPrompt := False;
    Result.ResourceOptions.SilentMode := True;
    Result.Params.Values['Database'] := LCaminho;
    Result.Params.Values['OpenMode'] := 'ReadWrite';
    Result.Params.Values['LockingMode'] := 'Normal';
    Result.Params.Values['SharedCache'] := 'False';
    Result.Params.Values['DateTimeFormat'] := 'String';
    Result.UpdateOptions.LockWait := True;
    Result.Connected := True;
  except
    Result.Free;
    raise;
  end;
end;

function EscaparLike(const ATexto: string): string;
begin
  Result := ATexto
    .Replace('\', '\\', [rfReplaceAll])
    .Replace('%', '\%', [rfReplaceAll])
    .Replace('_', '\_', [rfReplaceAll]);
end;

function FormatarDataBR(AData: TDateTime): string;
var
  LFmt: TFormatSettings;
begin
  LFmt := TFormatSettings.Invariant;
  LFmt.DateSeparator := '/';
  Result := FormatDateTime('dd/mm/yyyy', AData, LFmt);
end;

function FormatarDataCampo(ACampo: TField): string;
begin
  if (ACampo = nil) or ACampo.IsNull or ACampo.AsString.Trim.IsEmpty then
    Exit('');
  Result := FormatarDataBR(ACampo.AsDateTime);
end;

function FormatarMoeda(AValor: Currency): string;
var
  LFmt: TFormatSettings;
begin
  LFmt := TFormatSettings.Invariant;
  LFmt.ThousandSeparator := '.';
  LFmt.DecimalSeparator := ',';
  Result := FormatFloat('#,##0.00', AValor, LFmt);
end;

function FormatarPercentual(AValor: Double): string;
var
  LFmt: TFormatSettings;
begin
  LFmt := TFormatSettings.Invariant;
  LFmt.ThousandSeparator := '.';
  LFmt.DecimalSeparator := ',';
  Result := FormatFloat('#,##0.00', AValor, LFmt) + '%';
end;

function FormatarTaxRate(AValor: Double): string;
var
  LFmt: TFormatSettings;
begin
  LFmt := TFormatSettings.Invariant;
  LFmt.DecimalSeparator := ',';
  LFmt.ThousandSeparator := #0;
  Result := FormatFloat('0.######', AValor, LFmt);
end;

procedure DefinirParametroTexto(AParam: TFDParam; const AValor: string);
var
  LTexto: string;
begin
  LTexto := AValor.Trim;
  AParam.DataType := ftString;
  if LTexto.IsEmpty then
    AParam.Clear
  else
    AParam.AsString := LTexto;
end;

function ListarClientes(const ABusca: string;
  out ATemMais: Boolean): TObjectList<TClienteResumo>;
var
  LConn: TFDConnection;
  LQuery: TFDQuery;
  LBusca: string;
  LCustNo: Integer;
  LEhNumero: Boolean;
  LItem: TClienteResumo;
begin
  ATemMais := False;
  Result := TObjectList<TClienteResumo>.Create(True);
  try
    LConn := CriarConexao;
    try
      LQuery := TFDQuery.Create(nil);
      try
        LQuery.Connection := LConn;
        LBusca := ABusca.Trim;

        if LBusca.IsEmpty then
        begin
          LQuery.SQL.Text :=
            'SELECT CustNo, Company, City, Country, Phone, LastInvoiceDate ' +
            'FROM CUSTOMER ' +
            'ORDER BY Company COLLATE NOCASE, CustNo ' +
            'LIMIT :Limite';
          LQuery.ParamByName('Limite').AsInteger := CLimiteListagemClientes + 1;
        end
        else
        begin
          LEhNumero := TryStrToInt(LBusca, LCustNo);
          if LEhNumero then
          begin
            LQuery.SQL.Text :=
              'SELECT CustNo, Company, City, Country, Phone, LastInvoiceDate ' +
              'FROM CUSTOMER ' +
              'WHERE Company LIKE :Padrao ESCAPE ''\'' OR CustNo = :CustNo ' +
              'ORDER BY Company COLLATE NOCASE, CustNo ' +
              'LIMIT :Limite';
            LQuery.ParamByName('Padrao').AsString := '%' + EscaparLike(LBusca) + '%';
            LQuery.ParamByName('CustNo').AsInteger := LCustNo;
            LQuery.ParamByName('Limite').AsInteger := CLimiteListagemClientes + 1;
          end
          else
          begin
            LQuery.SQL.Text :=
              'SELECT CustNo, Company, City, Country, Phone, LastInvoiceDate ' +
              'FROM CUSTOMER ' +
              'WHERE Company LIKE :Padrao ESCAPE ''\'' ' +
              'ORDER BY Company COLLATE NOCASE, CustNo ' +
              'LIMIT :Limite';
            LQuery.ParamByName('Padrao').AsString := '%' + EscaparLike(LBusca) + '%';
            LQuery.ParamByName('Limite').AsInteger := CLimiteListagemClientes + 1;
          end;
        end;

        LQuery.Open;
        while not LQuery.Eof do
        begin
          if Result.Count >= CLimiteListagemClientes then
          begin
            ATemMais := True;
            Break;
          end;
          LItem := TClienteResumo.Create;
          LItem.CustNo := LQuery.FieldByName('CustNo').AsInteger;
          LItem.Company := LQuery.FieldByName('Company').AsString;
          LItem.City := LQuery.FieldByName('City').AsString;
          LItem.Country := LQuery.FieldByName('Country').AsString;
          LItem.Phone := LQuery.FieldByName('Phone').AsString;
          LItem.LastInvoiceDate := FormatarDataCampo(
            LQuery.FieldByName('LastInvoiceDate'));
          Result.Add(LItem);
          LQuery.Next;
        end;
      finally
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

function ObterCliente(ACustNo: Integer; out ADados: TDadosCliente;
  out AUltimaFatura: string): Boolean;
var
  LConn: TFDConnection;
  LQuery: TFDQuery;
begin
  ADados := Default(TDadosCliente);
  AUltimaFatura := '';

  LConn := CriarConexao;
  try
    LQuery := TFDQuery.Create(nil);
    try
      LQuery.Connection := LConn;
      LQuery.SQL.Text :=
        'SELECT CustNo, Company, Addr1, Addr2, City, State, Zip, Country, ' +
        '       Phone, FAX, TaxRate, Contact, LastInvoiceDate ' +
        'FROM CUSTOMER ' +
        'WHERE CustNo = :CustNo';
      LQuery.ParamByName('CustNo').AsInteger := ACustNo;
      LQuery.Open;

      if LQuery.Eof then
        Exit(False);

      ADados.Company := LQuery.FieldByName('Company').AsString;
      ADados.Addr1 := LQuery.FieldByName('Addr1').AsString;
      ADados.Addr2 := LQuery.FieldByName('Addr2').AsString;
      ADados.City := LQuery.FieldByName('City').AsString;
      ADados.State := LQuery.FieldByName('State').AsString;
      ADados.Zip := LQuery.FieldByName('Zip').AsString;
      ADados.Country := LQuery.FieldByName('Country').AsString;
      ADados.Phone := LQuery.FieldByName('Phone').AsString;
      ADados.FAX := LQuery.FieldByName('FAX').AsString;
      if LQuery.FieldByName('TaxRate').IsNull then
        ADados.TaxRate := ''
      else
        ADados.TaxRate := FormatarTaxRate(LQuery.FieldByName('TaxRate').AsFloat);
      ADados.Contact := LQuery.FieldByName('Contact').AsString;
      AUltimaFatura := FormatarDataCampo(
        LQuery.FieldByName('LastInvoiceDate'));
      Result := True;
    finally
      LQuery.Free;
    end;
  finally
    LConn.Free;
  end;
end;

function InserirCliente(const ADados: TDadosCliente; out ACustNo: Integer;
  out AErros: TErrosCliente): Boolean;
var
  LTaxRate: Double;
  LConn: TFDConnection;
  LQuery: TFDQuery;
begin
  ACustNo := 0;
  AErros := ValidarDadosCliente(ADados, LTaxRate);
  if Length(AErros) > 0 then
    Exit(False);

  LConn := CriarConexao;
  try
    LConn.StartTransaction;
    try
      ACustNo := ProximoNumeroCliente(LConn);

      LQuery := TFDQuery.Create(nil);
      try
        LQuery.Connection := LConn;
        LQuery.SQL.Text :=
          'INSERT INTO CUSTOMER ' +
          '  (CustNo, Company, Addr1, Addr2, City, State, Zip, Country, ' +
          '   Phone, FAX, TaxRate, Contact) ' +
          'VALUES ' +
          '  (:CustNo, :Company, :Addr1, :Addr2, :City, :State, :Zip, :Country, ' +
          '   :Phone, :FAX, :TaxRate, :Contact)';
        LQuery.ParamByName('CustNo').AsInteger := ACustNo;
        DefinirParametroTexto(LQuery.ParamByName('Company'), ADados.Company);
        DefinirParametroTexto(LQuery.ParamByName('Addr1'), ADados.Addr1);
        DefinirParametroTexto(LQuery.ParamByName('Addr2'), ADados.Addr2);
        DefinirParametroTexto(LQuery.ParamByName('City'), ADados.City);
        DefinirParametroTexto(LQuery.ParamByName('State'), ADados.State);
        DefinirParametroTexto(LQuery.ParamByName('Zip'), ADados.Zip);
        DefinirParametroTexto(LQuery.ParamByName('Country'), ADados.Country);
        DefinirParametroTexto(LQuery.ParamByName('Phone'), ADados.Phone);
        DefinirParametroTexto(LQuery.ParamByName('FAX'), ADados.FAX);
        LQuery.ParamByName('TaxRate').AsFloat := LTaxRate;
        DefinirParametroTexto(LQuery.ParamByName('Contact'), ADados.Contact);
        LQuery.ExecSQL;
      finally
        LQuery.Free;
      end;

      LConn.Commit;
      Result := True;
    except
      if LConn.InTransaction then
        LConn.Rollback;
      raise;
    end;
  finally
    LConn.Free;
  end;
end;

function AtualizarCliente(ACustNo: Integer; const ADados: TDadosCliente;
  out AErros: TErrosCliente; out AEncontrado: Boolean;
  out AUltimaFatura: string): Boolean;
var
  LTaxRate: Double;
  LConn: TFDConnection;
  LQuery: TFDQuery;
begin
  AErros := nil;
  AEncontrado := False;
  AUltimaFatura := '';

  LConn := CriarConexao;
  try
    LQuery := TFDQuery.Create(nil);
    try
      LQuery.Connection := LConn;
      LQuery.SQL.Text :=
        'SELECT LastInvoiceDate FROM CUSTOMER WHERE CustNo = :CustNo';
      LQuery.ParamByName('CustNo').AsInteger := ACustNo;
      LQuery.Open;
      if LQuery.Eof then
        Exit(False);
      AEncontrado := True;
      AUltimaFatura := FormatarDataCampo(
        LQuery.FieldByName('LastInvoiceDate'));
      LQuery.Close;

      AErros := ValidarDadosCliente(ADados, LTaxRate);
      if Length(AErros) > 0 then
        Exit(False);

      LConn.StartTransaction;
      try
        LQuery.SQL.Text :=
          'UPDATE CUSTOMER SET ' +
          '  Company = :Company, ' +
          '  Addr1 = :Addr1, ' +
          '  Addr2 = :Addr2, ' +
          '  City = :City, ' +
          '  State = :State, ' +
          '  Zip = :Zip, ' +
          '  Country = :Country, ' +
          '  Phone = :Phone, ' +
          '  FAX = :FAX, ' +
          '  TaxRate = :TaxRate, ' +
          '  Contact = :Contact ' +
          'WHERE CustNo = :CustNo';
        DefinirParametroTexto(LQuery.ParamByName('Company'), ADados.Company);
        DefinirParametroTexto(LQuery.ParamByName('Addr1'), ADados.Addr1);
        DefinirParametroTexto(LQuery.ParamByName('Addr2'), ADados.Addr2);
        DefinirParametroTexto(LQuery.ParamByName('City'), ADados.City);
        DefinirParametroTexto(LQuery.ParamByName('State'), ADados.State);
        DefinirParametroTexto(LQuery.ParamByName('Zip'), ADados.Zip);
        DefinirParametroTexto(LQuery.ParamByName('Country'), ADados.Country);
        DefinirParametroTexto(LQuery.ParamByName('Phone'), ADados.Phone);
        DefinirParametroTexto(LQuery.ParamByName('FAX'), ADados.FAX);
        LQuery.ParamByName('TaxRate').AsFloat := LTaxRate;
        DefinirParametroTexto(LQuery.ParamByName('Contact'), ADados.Contact);
        LQuery.ParamByName('CustNo').AsInteger := ACustNo;
        LQuery.ExecSQL;

        AEncontrado := LQuery.RowsAffected > 0;
        LConn.Commit;
        Result := AEncontrado;
      except
        if LConn.InTransaction then
          LConn.Rollback;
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
