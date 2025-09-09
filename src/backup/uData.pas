procedure TDataModuleMain.EnsureDatabase;
var
  schemaFile, sqlScript: string;
  sl: TStringList;
  i: Integer;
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
          sqlScript := '';
          for i := 0 to sl.Count - 1 do
          begin
            sqlScript := sqlScript + sl[i];
            if Pos(';', sl[i]) > 0 then
            begin
              DB.ExecuteDirect(sqlScript);
              sqlScript := '';
            end;
          end;
        finally
          sl.Free;
        end;
      end
      else
      begin
        // fallback schema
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

