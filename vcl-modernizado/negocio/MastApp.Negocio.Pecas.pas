unit MastApp.Negocio.Pecas;

interface

function PecaEmFalta(AEmPedido, AEmEstoque: Integer): Boolean;

implementation

function PecaEmFalta(AEmPedido, AEmEstoque: Integer): Boolean;
begin
  Result := AEmPedido > AEmEstoque;
end;

end.
