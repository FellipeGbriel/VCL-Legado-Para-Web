unit MastApp.Negocio.Pecas;

interface

function PecaEmFalta(AEmPedido, AEmEstoque: Integer): Boolean;
function CalcularNovoOnOrder(AOnOrderAtual, AVariacao: Integer): Integer;

implementation

function PecaEmFalta(AEmPedido, AEmEstoque: Integer): Boolean;
begin
  Result := AEmPedido > AEmEstoque;
end;

function CalcularNovoOnOrder(AOnOrderAtual, AVariacao: Integer): Integer;
begin
  Result := AOnOrderAtual + AVariacao;
  if Result < 0 then
    Result := 0;
end;

end.
