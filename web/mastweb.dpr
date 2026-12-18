program mastweb;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Web.WebReq,
  IdGlobal,
  IdSocketHandle,
  IdHTTPWebBrokerBridge,
  MastWeb.Modulo in 'MastWeb.Modulo.pas' {MastWebModule: TWebModule},
  MastWeb.Dados in 'MastWeb.Dados.pas',
  MastApp.Negocio.Clientes in '..\vcl-modernizado\negocio\MastApp.Negocio.Clientes.pas',
  MastWeb.DadosPedidos in 'MastWeb.DadosPedidos.pas',
  MastApp.Negocio.Pedidos in '..\vcl-modernizado\negocio\MastApp.Negocio.Pedidos.pas';

{$R *.res}

function LerPorta(out APorta: Word): Boolean;
var
  LValor: string;
  LNumero: Integer;
begin
  LValor := GetEnvironmentVariable('MASTWEB_PORTA').Trim;
  if LValor.IsEmpty then
  begin
    APorta := 8080;
    Exit(True);
  end;
  if not TryStrToInt(LValor, LNumero) or (LNumero < 1) or (LNumero > 65535) then
  begin
    WriteLn(ErrOutput, 'Erro: MASTWEB_PORTA deve ser um número entre 1 e 65535.');
    Exit(False);
  end;
  APorta := Word(LNumero);
  Result := True;
end;

function ValidarCredenciaisAmbiente: Boolean;
begin
  Result := (GetEnvironmentVariable('MASTWEB_USUARIO') <> '') and
    (GetEnvironmentVariable('MASTWEB_SENHA') <> '');
  if not Result then
    WriteLn(ErrOutput,
      'Erro: defina as variáveis de ambiente MASTWEB_USUARIO e MASTWEB_SENHA antes de iniciar o servidor.');
end;

procedure ExecutarServidor(APorta: Word);
var
  LServer: TIdHTTPWebBrokerBridge;
  LBinding: TIdSocketHandle;
begin
  if WebRequestHandler <> nil then
  begin
    WebRequestHandler.WebModuleClass := WebModuleClass;
    WebRequestHandler.MaxConnections := 100;
  end;

  LServer := TIdHTTPWebBrokerBridge.Create(nil);
  try
    LServer.Bindings.Clear;
    LBinding := LServer.Bindings.Add;
    LBinding.IP := '127.0.0.1';
    LBinding.Port := APorta;
    LBinding.IPVersion := Id_IPv4;
    LServer.DefaultPort := APorta;
    LServer.Active := True;
    try
      WriteLn(Format('MastApp Web ouvindo em http://127.0.0.1:%d', [APorta]));
      WriteLn('Pressione Enter para encerrar...');
      ReadLn;
    finally
      LServer.Active := False;
      LServer.Bindings.Clear;
    end;
  finally
    LServer.Free;
  end;
  FreeWebModules;
end;

var
  LPorta: Word;
begin
  try
    if not ValidarCredenciaisAmbiente then
    begin
      ExitCode := 1;
      Exit;
    end;
    if not LerPorta(LPorta) then
    begin
      ExitCode := 1;
      Exit;
    end;
    ExecutarServidor(LPorta);
  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, Format('Erro fatal: [%s] %s', [E.ClassName, E.Message]));
      ExitCode := 1;
    end;
  end;
end.
