program Migrador;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
  Data.DB,
  Bde.DBTables,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Option,
  FireDAC.Stan.Error,
  FireDAC.Stan.Def,
  FireDAC.Stan.Pool,
  FireDAC.Stan.Async,
  FireDAC.Stan.Param,
  FireDAC.Stan.ExprFuncs,
  FireDAC.UI.Intf,
  FireDAC.ConsoleUI.Wait, // registra IFDGUIxWaitCursor exigido por TFDBatchMove em app console
  FireDAC.Phys.Intf,
  FireDAC.Phys,
  FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteDef,
  FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.DApt.Intf,
  FireDAC.DApt,
  FireDAC.DatS,
  FireDAC.Comp.Client,
  FireDAC.Comp.DataSet,
  FireDAC.Comp.BatchMove,
  FireDAC.Comp.BatchMove.DataSet,
  FireDAC.Comp.BatchMove.SQL;

const
  BDE_ALIAS = 'DBDEMOS';

  TABLES: array[0..8] of string = (
    'VENDORS',
    'PARTS',
    'EMPLOYEE',
    'CUSTOMER',
    'ORDERS',
    'ITEMS',
    'NEXTCUST',
    'NEXTORD',
    'NEXTITEM'
  );

type
  TMigrationStat = record
    TableName: string;
    ParadoxCount: Integer;
    SQLiteCount: Integer;
  end;

function ResolveDestPath: string;
begin
  if ParamCount >= 1 then
    Result := ExpandFileName(ParamStr(1))
  else
    Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\dados\mastapp.db');
end;

procedure PrepareDestFile(const DestPath: string);
var
  DestDir: string;
begin
  DestDir := ExtractFileDir(DestPath);
  if (DestDir <> '') and not DirectoryExists(DestDir) then
    if not ForceDirectories(DestDir) then
      raise Exception.CreateFmt('Nao foi possivel criar a pasta de destino: %s', [DestDir]);

  if FileExists(DestPath) then
    if not DeleteFile(DestPath) then
      raise Exception.CreateFmt('Nao foi possivel apagar o banco existente: %s', [DestPath]);
end;

procedure CreateSchema(Conn: TFDConnection);
begin
  Conn.ExecSQL(
    'CREATE TABLE CUSTOMER (' +
    '  CustNo          INT NOT NULL,' +
    '  Company         VARCHAR(30),' +
    '  Addr1           VARCHAR(30),' +
    '  Addr2           VARCHAR(30),' +
    '  City            VARCHAR(15),' +
    '  State           VARCHAR(20),' +
    '  Zip             VARCHAR(10),' +
    '  Country         VARCHAR(20),' +
    '  Phone           VARCHAR(15),' +
    '  FAX             VARCHAR(15),' +
    '  TaxRate         FLOAT,' +
    '  Contact         VARCHAR(20),' +
    '  LastInvoiceDate DATETIME,' +
    '  PRIMARY KEY (CustNo)' +
    ')');
  Conn.ExecSQL('CREATE INDEX IDX_CUSTOMER_COMPANY ON CUSTOMER (Company)');

  Conn.ExecSQL(
    'CREATE TABLE VENDORS (' +
    '  VendorNo   INT NOT NULL,' +
    '  VendorName VARCHAR(30),' +
    '  Address1   VARCHAR(30),' +
    '  Address2   VARCHAR(30),' +
    '  City       VARCHAR(20),' +
    '  State      VARCHAR(20),' +
    '  Zip        VARCHAR(10),' +
    '  Country    VARCHAR(15),' +
    '  Phone      VARCHAR(15),' +
    '  FAX        VARCHAR(15),' +
    '  Preferred  BOOLEAN,' +
    '  PRIMARY KEY (VendorNo)' +
    ')');

  Conn.ExecSQL(
    'CREATE TABLE PARTS (' +
    '  PartNo      INT NOT NULL,' +
    '  VendorNo    INT,' +
    '  Description VARCHAR(30),' +
    '  OnHand      INT,' +
    '  OnOrder     INT,' +
    '  Cost        CURRENCY,' +
    '  ListPrice   CURRENCY,' +
    '  PRIMARY KEY (PartNo)' +
    ')');
  Conn.ExecSQL('CREATE INDEX IDX_PARTS_DESCRIPTION ON PARTS (Description)');
  Conn.ExecSQL('CREATE INDEX IDX_PARTS_VENDORNO ON PARTS (VendorNo)');

  Conn.ExecSQL(
    'CREATE TABLE EMPLOYEE (' +
    '  EmpNo     INT NOT NULL,' +
    '  LastName  VARCHAR(20),' +
    '  FirstName VARCHAR(15),' +
    '  PhoneExt  VARCHAR(4),' +
    '  HireDate  DATETIME,' +
    '  Salary    FLOAT,' +
    '  PRIMARY KEY (EmpNo)' +
    ')');
  Conn.ExecSQL('CREATE INDEX IDX_EMPLOYEE_NAME ON EMPLOYEE (LastName, FirstName)');

  Conn.ExecSQL(
    'CREATE TABLE ORDERS (' +
    '  OrderNo       INT NOT NULL,' +
    '  CustNo        INT NOT NULL,' +
    '  SaleDate      DATETIME,' +
    '  ShipDate      DATETIME,' +
    '  EmpNo         INT NOT NULL,' +
    '  ShipToContact VARCHAR(20),' +
    '  ShipToAddr1   VARCHAR(30),' +
    '  ShipToAddr2   VARCHAR(30),' +
    '  ShipToCity    VARCHAR(15),' +
    '  ShipToState   VARCHAR(20),' +
    '  ShipToZip     VARCHAR(10),' +
    '  ShipToCountry VARCHAR(20),' +
    '  ShipToPhone   VARCHAR(15),' +
    '  ShipVIA       VARCHAR(7),' +
    '  PO            VARCHAR(15),' +
    '  Terms         VARCHAR(7),' +
    '  PaymentMethod VARCHAR(7),' +
    '  ItemsTotal    CURRENCY,' +
    '  TaxRate       FLOAT,' +
    '  Freight       CURRENCY,' +
    '  AmountPaid    CURRENCY,' +
    '  PRIMARY KEY (OrderNo)' +
    ')');
  Conn.ExecSQL('CREATE INDEX IDX_ORDERS_CUSTNO ON ORDERS (CustNo)');

  Conn.ExecSQL(
    'CREATE TABLE ITEMS (' +
    '  OrderNo  INT NOT NULL,' +
    '  ItemNo   INT NOT NULL,' +
    '  PartNo   INT,' +
    '  Qty      INT,' +
    '  Discount FLOAT,' +
    '  PRIMARY KEY (OrderNo, ItemNo)' +
    ')');
  Conn.ExecSQL('CREATE INDEX IDX_ITEMS_PARTNO ON ITEMS (PartNo)');

  Conn.ExecSQL(
    'CREATE TABLE NEXTCUST (' +
    '  NewCust INT' +
    ')');

  Conn.ExecSQL(
    'CREATE TABLE NEXTORD (' +
    '  NewKey INT' +
    ')');

  Conn.ExecSQL(
    'CREATE TABLE NEXTITEM (' +
    '  NewKey INT' +
    ')');
end;

function CopyTable(Conn: TFDConnection; const TableName: string): Integer;
var
  SrcTable: TTable;
  BatchMove: TFDBatchMove;
  Reader: TFDBatchMoveDataSetReader;
  Writer: TFDBatchMoveSQLWriter;
begin
  // Usa somente TTable (BDE Local SQL/TQuery gera AV em IDAPI32.DLL neste Windows).
  SrcTable := TTable.Create(nil);
  BatchMove := TFDBatchMove.Create(nil);
  try
    SrcTable.DatabaseName := BDE_ALIAS;
    SrcTable.TableName := TableName;
    SrcTable.ReadOnly := True;
    SrcTable.Open;

    Reader := TFDBatchMoveDataSetReader.Create(BatchMove);
    Reader.DataSet := SrcTable;

    Writer := TFDBatchMoveSQLWriter.Create(BatchMove);
    Writer.Connection := Conn;
    Writer.TableName := TableName;

    BatchMove.Reader := Reader;
    BatchMove.Writer := Writer;
    BatchMove.Mode := dmAlwaysInsert;
    // Remove poUseTransactions para nao comitar a transacao externa entre tabelas,
    // mantendo CommitCount > 0 exigido por TFDBatchMoveSQLDriver.CheckDefined (ArrayDML).
    BatchMove.Options := [poIdentityInsert, poSkipUnmatchedDestFields];
    BatchMove.CommitCount := 500;
    BatchMove.Execute;

    Result := BatchMove.ReadCount;
  finally
    BatchMove.Free;
    SrcTable.Free;
  end;
end;

procedure RunMigration;
var
  DestPath: string;
  Conn: TFDConnection;
  Stats: array[Low(TABLES)..High(TABLES)] of TMigrationStat;
  I: Integer;
begin
  DestPath := ResolveDestPath;
  PrepareDestFile(DestPath);

  Conn := TFDConnection.Create(nil);
  try
    Conn.DriverName := 'SQLite';
    Conn.LoginPrompt := False;
    Conn.Params.Values['Database'] := DestPath;
    Conn.Params.Values['OpenMode'] := 'CreateUTF8';
    Conn.Params.Values['DateTimeFormat'] := 'String';
    Conn.Connected := True;

    CreateSchema(Conn);

    Conn.StartTransaction;
    try
      for I := Low(TABLES) to High(TABLES) do
      begin
        Stats[I].TableName := TABLES[I];
        Stats[I].ParadoxCount := CopyTable(Conn, TABLES[I]);
      end;
      Conn.Commit;
    except
      if Conn.InTransaction then
        Conn.Rollback;
      raise;
    end;

    Writeln('Migracao concluida: ', DestPath);
    Writeln;
    Writeln(Format('%-12s %10s %10s', ['Tabela', 'Paradox', 'SQLite']));
    Writeln(StringOfChar('-', 34));
    for I := Low(TABLES) to High(TABLES) do
    begin
      Stats[I].SQLiteCount := Conn.ExecSQLScalar('SELECT COUNT(*) FROM ' + Stats[I].TableName);
      Writeln(Format('%-12s %10d %10d', [
        Stats[I].TableName,
        Stats[I].ParadoxCount,
        Stats[I].SQLiteCount
      ]));
    end;
  finally
    Conn.Free;
  end;
end;

begin
  try
    RunMigration;
  except
    on E: Exception do
    begin
      Writeln(ErrOutput, 'Erro na migracao (', E.ClassName, '): ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
