unit uImporters;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uModels;

procedure ImportMpesaCSV(const FilePath: string);
procedure ImportOrdersCSV(const FilePath: string);
// Stubs for future API integrations
procedure SyncShopify(const StoreDomain, AccessToken: string);

implementation

uses
  uData, uUtils, sqldb, db, DateUtils, StrUtils;

procedure ImportMpesaCSV(const FilePath: string);
var
  sl: TStringList;
  i: Integer;
  cols: TStringArray;
  ref, amountStr, phone, name, txTime: string;
  amount: Double;
begin
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FilePath);
    // Expect header row; adjust mapping as needed
    for i := 1 to sl.Count - 1 do
    begin
      cols := ParseCSVLine(sl[i]);
      if Length(cols) < 5 then Continue;
      ref := Trim(cols[0]);
      amountStr := Trim(StringReplace(cols[1], ',', '', [rfReplaceAll]));
      phone := NormalizePhone(cols[2]);
      name := Trim(cols[3]);
      txTime := Trim(cols[4]); // assume ISO string
      amount := StrToFloatDef(amountStr, 0);

      with DataModuleMain do
      begin
        Q.Close;
        Q.SQL.Text := 'INSERT OR IGNORE INTO payments (mpesa_ref, amount, payer_phone, payer_name, tx_time) '+
                      'VALUES (:r,:a,:p,:n,:t)';
        Q.ParamByName('r').AsString := ref;
        Q.ParamByName('a').AsFloat := amount;
        Q.ParamByName('p').AsString := phone;
        Q.ParamByName('n').AsString := name;
        Q.ParamByName('t').AsString := txTime;
        TX.StartTransaction;
        try
          Q.ExecSQL;
          TX.Commit;
        except
          TX.Rollback;
          raise;
        end;
      end;
    end;
  finally
    sl.Free;
  end;
end;

procedure ImportOrdersCSV(const FilePath: string);
var
  sl: TStringList;
  i: Integer;
  cols: TStringArray;
  src, orderNo, phone, orderTime, amountStr: string;
  amount: Double;
begin
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FilePath);
    // Expect header row; adjust mapping as needed
    for i := 1 to sl.Count - 1 do
    begin
      cols := ParseCSVLine(sl[i]);
      if Length(cols) < 5 then Continue;
      src := Trim(cols[0]);
      orderNo := Trim(cols[1]);
      phone := NormalizePhone(cols[2]);
      amountStr := Trim(StringReplace(cols[3], ',', '', [rfReplaceAll]));
      orderTime := Trim(cols[4]);
      amount := StrToFloatDef(amountStr, 0);

      with DataModuleMain do
      begin
        Q.Close;
        Q.SQL.Text := 'INSERT INTO orders (source, order_no, customer_phone, amount_due, order_time) '+
                      'VALUES (:s,:o,:p,:a,:t)';
        Q.ParamByName('s').AsString := src;
        Q.ParamByName('o').AsString := orderNo;
        Q.ParamByName('p').AsString := phone;
        Q.ParamByName('a').AsFloat := amount;
        Q.ParamByName('t').AsString := orderTime;
        TX.StartTransaction;
        try
          Q.ExecSQL;
          TX.Commit;
        except
          TX.Rollback;
          raise;
        end;
      end;
    end;
  finally
    sl.Free;
  end;
end;

procedure SyncShopify(const StoreDomain, AccessToken: string);
begin
  // TODO: implement REST fetch of orders and insert into 'orders' table.
  // Suggested approach:
  // 1) GET https://{store}/admin/api/2025-01/orders.json?status=any&created_at_min=...
  // 2) Parse JSON; for each order: insert with source='Shopify'
  // 3) Store a 'last_sync' timestamp in settings table
  raise Exception.Create('Shopify sync not implemented in MVP skeleton.');
end;

end.