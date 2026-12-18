unit MastWeb.Modulo;

interface

uses
  System.SysUtils, System.Classes, Web.HTTPApp, Web.WebFileDispatcher,
  Web.Stencils, MastApp.Negocio.Clientes;

type
  TMastWebModule = class(TWebModule)
    WebSessionManager: TWebSessionManager;
    WebFormsAuthenticator: TWebFormsAuthenticator;
    WebAuthorizer: TWebAuthorizer;
    WebStencilsEngine: TWebStencilsEngine;
    WebFileDispatcher: TWebFileDispatcher;
    procedure WebModuleCreate(Sender: TObject);
    procedure WebModuleBeforeDispatch(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure WebModuleException(Sender: TObject; E: Exception;
      var Handled: Boolean);
    procedure WebSessionManagerIdStored(Sender: TCustomWebSessionManager;
      Request: TWebRequest; Response: TWebResponse; Cookie: TCookie;
      const SessionId: string);
    procedure WebFormsAuthenticatorAuthenticate(Sender: TCustomWebAuthenticator;
      Request: TWebRequest; const UserName, Password: string;
      var Roles: string; var Success: Boolean);
    procedure WebStencilsEngineError(Sender: TObject; const AMessage: string);
    procedure actInicioAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actLoginAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actClientesAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actClientesNovoGetAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actClientesNovoPostAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actClientesEditarGetAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actClientesEditarPostAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actPedidosAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actPedidosVerAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
    procedure actNaoEncontradoAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
  private
    function RenderizarTemplate(const ANomeArquivo, ATitulo: string;
      const AConfigurar: TProc<TWebStencilsProcessor> = nil): string;
    procedure EnviarPagina(Response: TWebResponse; const ANomeArquivo,
      ATitulo: string; AStatusCode: Integer = 200;
      const AConfigurar: TProc<TWebStencilsProcessor> = nil);
    procedure EnviarFormularioCliente(Response: TWebResponse; AModoEdicao: Boolean;
      ACustNo: Integer; const ADados: TDadosCliente; const AUltimaFatura: string;
      ASalvo: Boolean; const AErros: TErrosCliente; AStatusCode: Integer);
  public
  end;

var
  WebModuleClass: TComponentClass = TMastWebModule;

implementation

{%CLASSGROUP 'System.Classes.TPersistent'}

{$R *.dfm}

uses
  System.Generics.Collections, System.IOUtils, System.NetEncoding,
  System.SyncObjs, MastWeb.Dados, MastWeb.DadosPedidos;

type
  TEstadoListaClientes = class
  private
    FBusca: string;
    FTemMais: Boolean;
    FSemResultados: Boolean;
  public
    property Busca: string read FBusca write FBusca;
    property TemMais: Boolean read FTemMais write FTemMais;
    property SemResultados: Boolean read FSemResultados write FSemResultados;
  end;

  TEstadoListaPedidos = class
  private
    FBusca: string;
    FDe: string;
    FAte: string;
    FTemCliente: Boolean;
    FClienteId: Integer;
    FClienteNome: string;
    FUrlSemCliente: string;
    FTemMais: Boolean;
    FSemResultados: Boolean;
    FTemErro: Boolean;
    FErro: string;
  public
    property Busca: string read FBusca write FBusca;
    property De: string read FDe write FDe;
    property Ate: string read FAte write FAte;
    property TemCliente: Boolean read FTemCliente write FTemCliente;
    property ClienteId: Integer read FClienteId write FClienteId;
    property ClienteNome: string read FClienteNome write FClienteNome;
    property UrlSemCliente: string read FUrlSemCliente write FUrlSemCliente;
    property TemMais: Boolean read FTemMais write FTemMais;
    property SemResultados: Boolean read FSemResultados write FSemResultados;
    property TemErro: Boolean read FTemErro write FTemErro;
    property Erro: string read FErro write FErro;
  end;

  TFormularioCliente = class
  private
    FCustNo: Integer;
    FModoEdicao: Boolean;
    FActionUrl: string;
    FTituloPagina: string;
    FSalvo: Boolean;
    FTemErros: Boolean;
    FLastInvoiceDate: string;
    FCompany: string;
    FAddr1: string;
    FAddr2: string;
    FCity: string;
    FState: string;
    FZip: string;
    FCountry: string;
    FPhone: string;
    FFAX: string;
    FTaxRate: string;
    FContact: string;
  public
    property CustNo: Integer read FCustNo write FCustNo;
    property ModoEdicao: Boolean read FModoEdicao write FModoEdicao;
    property ActionUrl: string read FActionUrl write FActionUrl;
    property TituloPagina: string read FTituloPagina write FTituloPagina;
    property Salvo: Boolean read FSalvo write FSalvo;
    property TemErros: Boolean read FTemErros write FTemErros;
    property LastInvoiceDate: string read FLastInvoiceDate write FLastInvoiceDate;
    property Company: string read FCompany write FCompany;
    property Addr1: string read FAddr1 write FAddr1;
    property Addr2: string read FAddr2 write FAddr2;
    property City: string read FCity write FCity;
    property State: string read FState write FState;
    property Zip: string read FZip write FZip;
    property Country: string read FCountry write FCountry;
    property Phone: string read FPhone write FPhone;
    property FAX: string read FFAX write FFAX;
    property TaxRate: string read FTaxRate write FTaxRate;
    property Contact: string read FContact write FContact;
  end;

var
  GLogLock: TCriticalSection;

procedure RegistrarErroConsole(const AMensagem: string);
begin
  GLogLock.Enter;
  try
    WriteLn(ErrOutput, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' [ERRO] ' + AMensagem);
    Flush(ErrOutput); // sem isto, com a saída redirecionada o erro fica no buffer
  finally
    GLogLock.Leave;
  end;
end;

function ComparacaoTempoConstante(const A, B: string): Boolean;
var
  LA, LB: TBytes;
  I: Integer;
  LDiff: Cardinal;
begin
  LA := TEncoding.UTF8.GetBytes(A);
  LB := TEncoding.UTF8.GetBytes(B);
  LDiff := Cardinal(Length(LA)) xor Cardinal(Length(LB));
  for I := 0 to Length(LA) - 1 do
    if I < Length(LB) then
      LDiff := LDiff or Cardinal(LA[I] xor LB[I]);
  Result := LDiff = 0;
end;

function ReturnUrlValido(const AUrl: string): Boolean;
begin
  if AUrl.IsEmpty then
    Exit(True);
  // Deve começar com uma única "/" (recusa "//outro-site", esquemas externos etc.)
  if not AUrl.StartsWith('/') or AUrl.StartsWith('//') then
    Exit(False);
  // Recusa barra invertida e quebras de linha
  if (AUrl.IndexOf('\') >= 0) or (AUrl.IndexOf(#13) >= 0) or
     (AUrl.IndexOf(#10) >= 0) then
    Exit(False);
  Result := True;
end;

function TentarLerIdCliente(Request: TWebRequest; out ACustNo: Integer): Boolean;
var
  LTexto: string;
begin
  ACustNo := 0;
  LTexto := Request.QueryFields.Values['id'].Trim;
  Result := (not LTexto.IsEmpty) and TryStrToInt(LTexto, ACustNo);
end;

function TentarLerNumeroPositivo(const ATexto: string; out AValor: Integer): Boolean;
var
  LLimpo: string;
begin
  AValor := 0;
  LLimpo := ATexto.Trim;
  Result := (not LLimpo.IsEmpty) and TryStrToInt(LLimpo, AValor) and (AValor > 0);
end;

function TentarParsearDataIso(const ATexto: string; out AData: TDateTime): Boolean;
var
  I: Integer;
  LAno, LMes, LDia: Integer;
begin
  AData := 0;
  if (Length(ATexto) <> 10) or (ATexto[5] <> '-') or (ATexto[8] <> '-') then
    Exit(False);
  for I := 1 to 10 do
    if (I <> 5) and (I <> 8) and not CharInSet(ATexto[I], ['0'..'9']) then
      Exit(False);
  if not TryStrToInt(Copy(ATexto, 1, 4), LAno) or
     not TryStrToInt(Copy(ATexto, 6, 2), LMes) or
     not TryStrToInt(Copy(ATexto, 9, 2), LDia) then
    Exit(False);
  if (LAno < 1) or (LAno > 9999) or (LMes < 1) or (LMes > 12) or
     (LDia < 1) or (LDia > 31) then
    Exit(False);
  Result := TryEncodeDate(Word(LAno), Word(LMes), Word(LDia), AData);
end;

function MontarUrlSemCliente(const ABusca, ADe, AAte: string): string;
var
  LParams: TStringList;
  I: Integer;
begin
  LParams := TStringList.Create;
  try
    if not ABusca.Trim.IsEmpty then
      LParams.Add('q=' + TNetEncoding.URL.EncodeQuery(ABusca));
    if not ADe.IsEmpty then
      LParams.Add('de=' + TNetEncoding.URL.EncodeQuery(ADe));
    if not AAte.IsEmpty then
      LParams.Add('ate=' + TNetEncoding.URL.EncodeQuery(AAte));
    if LParams.Count = 0 then
      Result := '/pedidos'
    else
    begin
      Result := '/pedidos?' + LParams[0];
      for I := 1 to LParams.Count - 1 do
        Result := Result + '&' + LParams[I];
    end;
  finally
    LParams.Free;
  end;
end;

function LerDadosFormularioCliente(Request: TWebRequest): TDadosCliente;
begin
  Result := Default(TDadosCliente);
  Result.Company := Request.ContentFields.Values['company'];
  Result.Addr1 := Request.ContentFields.Values['addr1'];
  Result.Addr2 := Request.ContentFields.Values['addr2'];
  Result.City := Request.ContentFields.Values['city'];
  Result.State := Request.ContentFields.Values['state'];
  Result.Zip := Request.ContentFields.Values['zip'];
  Result.Country := Request.ContentFields.Values['country'];
  Result.Phone := Request.ContentFields.Values['phone'];
  Result.FAX := Request.ContentFields.Values['fax'];
  Result.TaxRate := Request.ContentFields.Values['taxrate'];
  Result.Contact := Request.ContentFields.Values['contact'];
end;

procedure TMastWebModule.WebModuleCreate(Sender: TObject);
var
  LBaseDir: string;
begin
  LBaseDir := ExtractFilePath(ParamStr(0));
  WebStencilsEngine.RootDirectory := TPath.Combine(LBaseDir, 'templates');
  WebFileDispatcher.RootDirectory := TPath.Combine(LBaseDir, 'static');
end;

procedure TMastWebModule.WebModuleBeforeDispatch(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LReturnUrl: string;
begin
  if (Request.MethodType = mtPost) and
     SameText(Request.InternalPathInfo, WebFormsAuthenticator.LoginURL) then
  begin
    LReturnUrl := Request.ContentFields.Values[WebFormsAuthenticator.ReturnURLParam];
    if not ReturnUrlValido(LReturnUrl) then
    begin
      Response.StatusCode := 400;
      Response.ContentType := 'text/plain; charset=UTF-8';
      Response.Content := 'Parâmetro returnUrl inválido.';
      Handled := True;
    end;
  end;
end;

procedure TMastWebModule.WebModuleException(Sender: TObject; E: Exception;
  var Handled: Boolean);
const
  CFallback500 =
    '<!DOCTYPE html><html lang="pt-BR"><head><meta charset="UTF-8">' +
    '<title>Erro interno - MastApp</title></head><body>' +
    '<h1>Erro interno do servidor</h1>' +
    '<p>Ocorreu um erro inesperado ao processar a requisição.</p>' +
    '</body></html>';
var
  LCaminho: string;
begin
  if Request <> nil then
    LCaminho := Request.Method + ' ' + Request.InternalPathInfo
  else
    LCaminho := '(sem requisição)';
  RegistrarErroConsole(Format('%s - %s: %s', [LCaminho, E.ClassName, E.Message]));

  if Response <> nil then
  begin
    try
      EnviarPagina(Response, 'erro.html', 'Erro interno', 500);
    except
      on ERender: Exception do
      begin
        RegistrarErroConsole(Format('Falha ao renderizar erro.html - %s: %s',
          [ERender.ClassName, ERender.Message]));
        Response.StatusCode := 500;
        Response.ContentType := 'text/html; charset=UTF-8';
        Response.Content := CFallback500;
      end;
    end;
  end;
  Handled := True;
end;

procedure TMastWebModule.WebSessionManagerIdStored(
  Sender: TCustomWebSessionManager; Request: TWebRequest;
  Response: TWebResponse; Cookie: TCookie; const SessionId: string);
begin
  if Cookie <> nil then
    Cookie.HttpOnly := True;
end;

procedure TMastWebModule.WebFormsAuthenticatorAuthenticate(
  Sender: TCustomWebAuthenticator; Request: TWebRequest;
  const UserName, Password: string; var Roles: string; var Success: Boolean);
var
  LUsuarioEsperado: string;
  LSenhaEsperada: string;
  LUsuarioOk: Boolean;
  LSenhaOk: Boolean;
begin
  LUsuarioEsperado := GetEnvironmentVariable('MASTWEB_USUARIO');
  LSenhaEsperada := GetEnvironmentVariable('MASTWEB_SENHA');
  // As duas comparações são feitas sempre: o "and" pararia na primeira falsa,
  // e o tempo de resposta indicaria se o usuário existe.
  LUsuarioOk := ComparacaoTempoConstante(UserName, LUsuarioEsperado);
  LSenhaOk := ComparacaoTempoConstante(Password, LSenhaEsperada);
  Success := (LUsuarioEsperado <> '') and (LSenhaEsperada <> '') and
    LUsuarioOk and LSenhaOk;
end;

procedure TMastWebModule.WebStencilsEngineError(Sender: TObject;
  const AMessage: string);
begin
  RegistrarErroConsole('WebStencils: ' + AMessage);
end;

function TMastWebModule.RenderizarTemplate(const ANomeArquivo, ATitulo: string;
  const AConfigurar: TProc<TWebStencilsProcessor>): string;
var
  LProc: TWebStencilsProcessor;
  LPagina: TStringList;
begin
  // Owner = Self é necessário para que o processor acesse Dispatcher.Request (@session e @query)
  LProc := TWebStencilsProcessor.Create(Self);
  try
    LProc.Engine := WebStencilsEngine;
    if not ATitulo.IsEmpty then
    begin
      LPagina := TStringList.Create;
      LPagina.Values['titulo'] := ATitulo;
      LProc.AddVar('pagina', LPagina, True);
    end;
    if Assigned(AConfigurar) then
      AConfigurar(LProc);
    LProc.InputFileName := TPath.Combine(WebStencilsEngine.RootDirectory, ANomeArquivo);
    Result := LProc.Content;
  finally
    LProc.Free;
  end;
end;

procedure TMastWebModule.EnviarPagina(Response: TWebResponse;
  const ANomeArquivo, ATitulo: string; AStatusCode: Integer;
  const AConfigurar: TProc<TWebStencilsProcessor>);
begin
  Response.StatusCode := AStatusCode;
  if AStatusCode = 422 then
    Response.ReasonString := 'Unprocessable Entity';
  // Páginas com dados não ficam guardadas no navegador, nem depois do Sair.
  Response.SetCustomHeader('Cache-Control', 'no-store');
  Response.ContentType := 'text/html; charset=UTF-8';
  Response.Content := RenderizarTemplate(ANomeArquivo, ATitulo, AConfigurar);
end;

procedure TMastWebModule.EnviarFormularioCliente(Response: TWebResponse;
  AModoEdicao: Boolean; ACustNo: Integer; const ADados: TDadosCliente;
  const AUltimaFatura: string; ASalvo: Boolean; const AErros: TErrosCliente;
  AStatusCode: Integer);
var
  LTitulo: string;
begin
  if AModoEdicao then
    LTitulo := Format('Editar cliente %d', [ACustNo])
  else
    LTitulo := 'Novo cliente';

  EnviarPagina(Response, 'cliente-form.html', LTitulo, AStatusCode,
    procedure(AProc: TWebStencilsProcessor)
    var
      LForm: TFormularioCliente;
      LErrosMapa: TStringList;
      LErro: TErroCampoCliente;
    begin
      LForm := TFormularioCliente.Create;
      LForm.CustNo := ACustNo;
      LForm.ModoEdicao := AModoEdicao;
      if AModoEdicao then
        LForm.ActionUrl := Format('/clientes/editar?id=%d', [ACustNo])
      else
        LForm.ActionUrl := '/clientes/novo';
      LForm.TituloPagina := LTitulo;
      LForm.Salvo := ASalvo;
      LForm.TemErros := Length(AErros) > 0;
      LForm.LastInvoiceDate := AUltimaFatura;
      LForm.Company := ADados.Company;
      LForm.Addr1 := ADados.Addr1;
      LForm.Addr2 := ADados.Addr2;
      LForm.City := ADados.City;
      LForm.State := ADados.State;
      LForm.Zip := ADados.Zip;
      LForm.Country := ADados.Country;
      LForm.Phone := ADados.Phone;
      LForm.FAX := ADados.FAX;
      LForm.TaxRate := ADados.TaxRate;
      LForm.Contact := ADados.Contact;
      AProc.AddVar('form', LForm, True);

      LErrosMapa := TStringList.Create;
      for LErro in AErros do
        LErrosMapa.Values[LErro.Campo] := LErro.Mensagem;
      AProc.AddVar('erros', LErrosMapa, True);
    end);
end;

procedure TMastWebModule.actInicioAction(Sender: TObject; Request: TWebRequest;
  Response: TWebResponse; var Handled: Boolean);
begin
  EnviarPagina(Response, 'inicio.html', 'Início', 200);
  Handled := True;
end;

procedure TMastWebModule.actLoginAction(Sender: TObject; Request: TWebRequest;
  Response: TWebResponse; var Handled: Boolean);
begin
  if not Request.GetFieldByName('HX-Request').Trim.IsEmpty then
    Response.CustomHeaders.Values['HX-Redirect'] := '/login';
  EnviarPagina(Response, 'login.html', 'Entrar', 200);
  Handled := True;
end;

procedure TMastWebModule.actClientesAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LBusca: string;
  LClientes: TObjectList<TClienteResumo>;
  LTemMais: Boolean;
  LEhHtmx: Boolean;
  LConfigurar: TProc<TWebStencilsProcessor>;
begin
  LBusca := Request.QueryFields.Values['q'];
  LClientes := ListarClientes(LBusca, LTemMais);
  try
    Response.SetCustomHeader('Vary', 'HX-Request, HX-History-Restore-Request');

    // No botão Voltar, se a página já saiu do histórico guardado, o HTMX a pede
    // de novo com HX-Request. Nesse caso ele precisa da página inteira.
    LEhHtmx := (not Request.GetFieldByName('HX-Request').Trim.IsEmpty) and
      Request.GetFieldByName('HX-History-Restore-Request').Trim.IsEmpty;

    LConfigurar :=
      procedure(AProc: TWebStencilsProcessor)
      var
        LEstado: TEstadoListaClientes;
      begin
        LEstado := TEstadoListaClientes.Create;
        LEstado.Busca := LBusca;
        LEstado.TemMais := LTemMais;
        LEstado.SemResultados := LClientes.Count = 0;
        AProc.AddVar('estado', LEstado, True);
        AProc.AddVar('clientes', LClientes, False);
      end;

    if LEhHtmx then
      EnviarPagina(Response, 'clientes-linhas.html', '', 200, LConfigurar)
    else
      EnviarPagina(Response, 'clientes.html', 'Clientes', 200, LConfigurar);
  finally
    LClientes.Free;
  end;
  Handled := True;
end;

procedure TMastWebModule.actClientesNovoGetAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LDados: TDadosCliente;
  LErros: TErrosCliente;
begin
  LDados := Default(TDadosCliente);
  LErros := nil;
  EnviarFormularioCliente(Response, False, 0, LDados, '', False, LErros, 200);
  Handled := True;
end;

procedure TMastWebModule.actClientesNovoPostAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LDados: TDadosCliente;
  LNovoCustNo: Integer;
  LErros: TErrosCliente;
begin
  LDados := LerDadosFormularioCliente(Request);
  if InserirCliente(LDados, LNovoCustNo, LErros) then
  begin
    Response.SendRedirect(Format('/clientes/editar?id=%d&salvo=1', [LNovoCustNo]));
    Handled := True;
    Exit;
  end;

  EnviarFormularioCliente(Response, False, 0, LDados, '', False, LErros, 422);
  Handled := True;
end;

procedure TMastWebModule.actClientesEditarGetAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LCustNo: Integer;
  LDados: TDadosCliente;
  LUltimaFatura: string;
  LSalvo: Boolean;
  LErros: TErrosCliente;
begin
  if (not TentarLerIdCliente(Request, LCustNo)) or
     (not ObterCliente(LCustNo, LDados, LUltimaFatura)) then
  begin
    EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
    Handled := True;
    Exit;
  end;

  LSalvo := Request.QueryFields.Values['salvo'] = '1';
  LErros := nil;
  EnviarFormularioCliente(Response, True, LCustNo, LDados, LUltimaFatura,
    LSalvo, LErros, 200);
  Handled := True;
end;

procedure TMastWebModule.actClientesEditarPostAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LCustNo: Integer;
  LDados: TDadosCliente;
  LErros: TErrosCliente;
  LEncontrado: Boolean;
  LUltimaFatura: string;
begin
  if not TentarLerIdCliente(Request, LCustNo) then
  begin
    EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
    Handled := True;
    Exit;
  end;

  LDados := LerDadosFormularioCliente(Request);
  if AtualizarCliente(LCustNo, LDados, LErros, LEncontrado, LUltimaFatura) then
  begin
    Response.SendRedirect(Format('/clientes/editar?id=%d&salvo=1', [LCustNo]));
    Handled := True;
    Exit;
  end;

  if not LEncontrado then
  begin
    EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
    Handled := True;
    Exit;
  end;

  EnviarFormularioCliente(Response, True, LCustNo, LDados, LUltimaFatura,
    False, LErros, 422);
  Handled := True;
end;

procedure TMastWebModule.actPedidosAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LBusca: string;
  LDeTexto: string;
  LAteTexto: string;
  LClienteTexto: string;
  LClienteId: Integer;
  LClienteNome: string;
  LFiltro: TFiltroPedidos;
  LErro: string;
  LPedidos: TObjectList<TPedidoResumo>;
  LTemMais: Boolean;
  LEhHtmx: Boolean;
  LStatus: Integer;
  LConfigurar: TProc<TWebStencilsProcessor>;
begin
  LFiltro := Default(TFiltroPedidos);
  LClienteTexto := Request.QueryFields.Values['cliente'].Trim;
  if not LClienteTexto.IsEmpty then
  begin
    if not TentarLerNumeroPositivo(LClienteTexto, LClienteId) then
    begin
      EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
      Handled := True;
      Exit;
    end;
    LFiltro.TemCliente := True;
    LFiltro.CustNo := LClienteId;
  end;

  LBusca := Request.QueryFields.Values['q'];
  LDeTexto := Request.QueryFields.Values['de'].Trim;
  LAteTexto := Request.QueryFields.Values['ate'].Trim;
  LFiltro.Busca := LBusca;
  LErro := '';

  if not LDeTexto.IsEmpty then
  begin
    if TentarParsearDataIso(LDeTexto, LFiltro.DataInicial) then
      LFiltro.TemDataInicial := True
    else
      LErro := 'Data inicial inválida. Use o formato aaaa-mm-dd.';
  end;

  if LErro.IsEmpty and (not LAteTexto.IsEmpty) then
  begin
    if TentarParsearDataIso(LAteTexto, LFiltro.DataFinal) then
      LFiltro.TemDataFinal := True
    else
      LErro := 'Data final inválida. Use o formato aaaa-mm-dd.';
  end;

  if LErro.IsEmpty and LFiltro.TemDataInicial and LFiltro.TemDataFinal then
  begin
    try
      ValidarPeriodoDatas(LFiltro.DataInicial, LFiltro.DataFinal);
    except
      on EMastNegocio do
        LErro := 'A data final não pode ser anterior à data inicial';
    end;
  end;

  Response.SetCustomHeader('Vary', 'HX-Request, HX-History-Restore-Request');

  LEhHtmx := (not Request.GetFieldByName('HX-Request').Trim.IsEmpty) and
    Request.GetFieldByName('HX-History-Restore-Request').Trim.IsEmpty;

  LClienteNome := '';
  if LFiltro.TemCliente and (not LEhHtmx) then
    LClienteNome := ObterNomeClienteFiltro(LFiltro.CustNo);

  LTemMais := False;
  if LErro.IsEmpty then
    LPedidos := ListarPedidos(LFiltro, LTemMais)
  else
    LPedidos := TObjectList<TPedidoResumo>.Create(True);
  try
    if LErro.IsEmpty then
      LStatus := 200
    else if LEhHtmx then
      LStatus := 200
    else
      LStatus := 422;

    LConfigurar :=
      procedure(AProc: TWebStencilsProcessor)
      var
        LEstado: TEstadoListaPedidos;
      begin
        LEstado := TEstadoListaPedidos.Create;
        LEstado.Busca := LBusca;
        LEstado.De := LDeTexto;
        LEstado.Ate := LAteTexto;
        LEstado.TemCliente := LFiltro.TemCliente;
        LEstado.ClienteId := LFiltro.CustNo;
        LEstado.ClienteNome := LClienteNome;
        LEstado.UrlSemCliente := MontarUrlSemCliente(LBusca, LDeTexto, LAteTexto);
        LEstado.TemMais := LTemMais;
        LEstado.SemResultados := LPedidos.Count = 0;
        LEstado.TemErro := not LErro.IsEmpty;
        LEstado.Erro := LErro;
        AProc.AddVar('estado', LEstado, True);
        AProc.AddVar('pedidos', LPedidos, False);
      end;

    if LEhHtmx then
      EnviarPagina(Response, 'pedidos-linhas.html', '', LStatus, LConfigurar)
    else
      EnviarPagina(Response, 'pedidos.html', 'Pedidos', LStatus, LConfigurar);
  finally
    LPedidos.Free;
  end;
  Handled := True;
end;

procedure TMastWebModule.actPedidosVerAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  LOrderNo: Integer;
  LPedido: TPedidoDetalhe;
begin
  if not TentarLerNumeroPositivo(Request.QueryFields.Values['id'], LOrderNo) then
  begin
    EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
    Handled := True;
    Exit;
  end;

  LPedido := ObterPedidoDetalhe(LOrderNo);
  if LPedido = nil then
  begin
    EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
    Handled := True;
    Exit;
  end;
  try
    EnviarPagina(Response, 'pedido-detalhe.html',
      Format('Pedido %d', [LPedido.OrderNo]), 200,
      procedure(AProc: TWebStencilsProcessor)
      begin
        AProc.AddVar('pedido', LPedido, False);
        AProc.AddVar('endereco', LPedido.EnderecoEntrega, False);
        AProc.AddVar('itens', LPedido.Itens, False);
      end);
  finally
    LPedido.Free;
  end;
  Handled := True;
end;

procedure TMastWebModule.actNaoEncontradoAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
begin
  EnviarPagina(Response, 'nao-encontrado.html', 'Página não encontrada', 404);
  Handled := True;
end;

initialization
  GLogLock := TCriticalSection.Create;

finalization
  GLogLock.Free;

end.
