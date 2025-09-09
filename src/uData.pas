unit uData;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, sqlite3conn, sqldb, db;

type
  { TDataModuleMain }
  TDataModuleMain = class(TDataModule)
  private
    FDBPath: string;
  public
    DB: TSQLite3Connection;
    TX: TSQLTransaction;
    Q: TSQLQuery;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EnsureDatabase;
    procedure ExecSQL(const SQL: string);
    function QueryToCSV(const SQL: string): string;
    property DBPath: string read FDBPath;
  end;

var
  DataModuleMain: TDataModuleMain;

implementation

uses
  FileUtil;

function AppDir: string;
begin
  Result := ExtractFilePath(ParamStr(0));
end;

constructor TDataModuleMain.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ForceDirectories(AppDir + 'data');
  FDBPath := AppDir + 'data' + DirectorySeparator + 'mpesamatch.db';

  DB := TSQLite3Connection.Create(Self);
  DB.DatabaseName := FDBPath;

  TX := TSQLTransaction.Create(Self);
  DB.Transaction := TX;

  Q := TSQLQuery.Create(Self);
  Q.DataBase := DB;
  Q.Transaction := TX;

  EnsureDatabase;
end;

destructor TDataModuleMain.Destroy;
begin
  Q.Free;
  TX.Free;
  DB.Free;
  inherited Destroy;
end;

procedure TDataModuleMain.EnsureDatabase;
var
  schemaFile, scriptText, stmt: string;
  sl: TStringList;
  i: Integer;
  ch: Char;
begin
  if not FileExists(FDBPath) then
  begin
    DB.Open;
    TX.StartTransaction;
    try
      schemaFile := ExtractFilePath(ParamStr(0)) + 'db' + DirectorySeparator + 'schema.sql';
      if FileExists(schemaFile) then
      begin
        sl := TStringList.Create;
        try
          sl.LoadFromFile(schemaFile);
          scriptText := sl.Text;
        finally
          sl.Free;
        end;
        // Simple semicolon splitter (no support for quoted semicolons, good for schema)
        stmt := '';
        for i := 1 to Length(scriptText) do
        begin
          ch := scriptText[i];
          if ch = ';' then
          begin
            if Trim(stmt) <> '' then
              DB.ExecuteDirect(stmt);
            stmt := '';
          end
          else
            stmt := stmt + ch;
        end;
        if Trim(stmt) <> '' then
          DB.ExecuteDirect(stmt);
      end
      else
      begin
        // fallback schema if file not found
        DB.ExecuteDirect('CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT);');
        DB.ExecuteDirect('CREATE TABLE IF NOT EXISTS payments (' +
          'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
          'mpesa_ref TEXT UNIQUE,' +
          'amount REAL,' +
          'payer_phone TEXT,' +
          'payer_name TEXT,' +
          'tx_time TEXT,' +
          'raw_json TEXT);');
        DB.ExecuteDirect('CREATE TABLE IF NOT EXISTS orders (' +
          'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
          'source TEXT,' +
          'order_no TEXT,' +
          'customer_phone TEXT,' +
          'amount_due REAL,' +
          'order_time TEXT,' +
          'raw_json TEXT);');
        DB.ExecuteDirect('CREATE TABLE IF NOT EXISTS matches (' +
          'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
          'payment_id INTEGER,' +
          'order_id INTEGER,' +
          'confidence INTEGER,' +
          'rule_used TEXT,' +
          'created_at TEXT DEFAULT CURRENT_TIMESTAMP);');
        DB.ExecuteDirect('CREATE INDEX IF NOT EXISTS idx_payments_ref ON payments(mpesa_ref);');
        DB.ExecuteDirect('CREATE INDEX IF NOT EXISTS idx_orders_no ON orders(order_no);');
      end;
      TX.Commit;
    except
      TX.Rollback;
      raise;
    end;
  end
  else
  begin
    DB.Open;
  end;
end;

procedure TDataModuleMain.ExecSQL(const SQL: string);
begin
  TX.StartTransaction;
  try
    DB.ExecuteDirect(SQL);
    TX.Commit;
  except
    TX.Rollback;
    raise;
  end;
end;

function TDataModuleMain.QueryToCSV(const SQL: string): string;
var
  i: Integer;
  line: string;
  sl: TStringList;
begin
  Q.Close;
  Q.SQL.Text := SQL;
  Q.Open;
  sl := TStringList.Create;
  try
    // header
    line := '';
    for i := 0 to Q.Fields.Count - 1 do
    begin
      if i > 0 then line := line + ',';
      line := line + '"' + StringReplace(Q.Fields[i].FieldName, '"', '""', [rfReplaceAll]) + '"';
    end;
    sl.Add(line);
    // rows
    while not Q.EOF do
    begin
      line := '';
      for i := 0 to Q.Fields.Count - 1 do
      begin
        if i > 0 then line := line + ',';
        line := line + '"' + StringReplace(Q.Fields[i].AsString, '"', '""', [rfReplaceAll]) + '"';
      end;
      sl.Add(line);
      Q.Next;
    end;
    Result := sl.Text;
  finally
    sl.Free;
    Q.Close;
  end;
end;

end.

