unit MastWeb.Modulo;

interface

uses
  System.SysUtils, System.Classes, Web.HTTPApp, Web.WebFileDispatcher,
  Web.Stencils;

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
    procedure actNaoEncontradoAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
  private
    function RenderizarTemplate(const ANomeArquivo, ATitulo: string): string;
    procedure EnviarPagina(Response: TWebResponse; const ANomeArquivo,
      ATitulo: string; AStatusCode: Integer = 200);
  public
  end;

var
  WebModuleClass: TComponentClass = TMastWebModule;

implementation

{%CLASSGROUP 'System.Classes.TPersistent'}

{$R *.dfm}

uses
  System.IOUtils, System.SyncObjs;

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
begin
  LUsuarioEsperado := GetEnvironmentVariable('MASTWEB_USUARIO');
  LSenhaEsperada := GetEnvironmentVariable('MASTWEB_SENHA');
  Success := (LUsuarioEsperado <> '') and (LSenhaEsperada <> '') and
    ComparacaoTempoConstante(UserName, LUsuarioEsperado) and
    ComparacaoTempoConstante(Password, LSenhaEsperada);
end;

procedure TMastWebModule.WebStencilsEngineError(Sender: TObject;
  const AMessage: string);
begin
  RegistrarErroConsole('WebStencils: ' + AMessage);
end;

function TMastWebModule.RenderizarTemplate(const ANomeArquivo,
  ATitulo: string): string;
var
  LProc: TWebStencilsProcessor;
  LPagina: TStringList;
begin
  // Owner = Self é necessário para que o processor acesse Dispatcher.Request (@session e @query)
  LProc := TWebStencilsProcessor.Create(Self);
  try
    LProc.Engine := WebStencilsEngine;
    LPagina := TStringList.Create;
    LPagina.Values['titulo'] := ATitulo;
    LProc.AddVar('pagina', LPagina, True);
    LProc.InputFileName := TPath.Combine(WebStencilsEngine.RootDirectory, ANomeArquivo);
    Result := LProc.Content;
  finally
    LProc.Free;
  end;
end;

procedure TMastWebModule.EnviarPagina(Response: TWebResponse;
  const ANomeArquivo, ATitulo: string; AStatusCode: Integer);
begin
  Response.StatusCode := AStatusCode;
  Response.ContentType := 'text/html; charset=UTF-8';
  Response.Content := RenderizarTemplate(ANomeArquivo, ATitulo);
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
