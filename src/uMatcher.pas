unit uMatcher;

{$mode objfpc}{$H+}

interface

procedure RunMatching(RequirePhoneMatch: Boolean = True; AmountTolerance: Double = 0.0);

implementation

uses
  uData, sqldb, db, SysUtils, Math;

procedure RunMatching(RequirePhoneMatch: Boolean; AmountTolerance: Double);
var
  qP, qO, qCheck: TSQLQuery;
  phone, orderPhone: string;
  payId, ordId: Integer;
  payAmt, ordAmt: Double;
  ruleUsed: string;
  confidence: Integer;
begin
  qP := TSQLQuery.Create(nil);
  qO := TSQLQuery.Create(nil);
  qCheck := TSQLQuery.Create(nil);
  try
    qP.DataBase := DataModuleMain.DB; qP.Transaction := DataModuleMain.TX;
    qO.DataBase := DataModuleMain.DB; qO.Transaction := DataModuleMain.TX;
    qCheck.DataBase := DataModuleMain.DB; qCheck.Transaction := DataModuleMain.TX;

    // Iterate unmatched payments
    qP.SQL.Text := 'SELECT p.id, p.payer_phone, p.amount FROM payments p '+
                   'LEFT JOIN matches m ON m.payment_id = p.id '+
                   'WHERE m.id IS NULL';
    qP.Open;
    while not qP.EOF do
    begin
      payId := qP.FieldByName('id').AsInteger;
      phone := qP.FieldByName('payer_phone').AsString;
      payAmt := qP.FieldByName('amount').AsFloat;

      // Candidate orders with same/close amount and optional phone
      if RequirePhoneMatch then
      begin
        qO.Close;
        qO.SQL.Text := 'SELECT id, customer_phone, amount_due FROM orders WHERE '+
                       'ABS(amount_due - :amt) <= :tol AND customer_phone = :ph '+
                       'AND id NOT IN (SELECT order_id FROM matches) '+
                       'ORDER BY ABS(amount_due - :amt) ASC';
        qO.ParamByName('ph').AsString := phone;
      end
      else
      begin
        qO.Close;
        qO.SQL.Text := 'SELECT id, customer_phone, amount_due FROM orders WHERE '+
                       'ABS(amount_due - :amt) <= :tol '+
                       'AND id NOT IN (SELECT order_id FROM matches) '+
                       'ORDER BY ABS(amount_due - :amt) ASC';
      end;
      qO.ParamByName('amt').AsFloat := payAmt;
      qO.ParamByName('tol').AsFloat := AmountTolerance;
      qO.Open;

      if not qO.EOF then
      begin
        ordId := qO.FieldByName('id').AsInteger;
        orderPhone := qO.FieldByName('customer_phone').AsString;
        ordAmt := qO.FieldByName('amount_due').AsFloat;

        if RequirePhoneMatch and (orderPhone = phone) then
        begin
          ruleUsed := 'AMOUNT+PHONE';
          confidence := 95;
        end
        else
        begin
          ruleUsed := 'AMOUNT_ONLY';
          confidence := 70;
        end;

        DataModuleMain.TX.StartTransaction;
        try
          DataModuleMain.DB.ExecuteDirect(Format(
            'INSERT INTO matches (payment_id, order_id, confidence, rule_used) VALUES (%d, %d, %d, ''%s'')',
            [payId, ordId, confidence, ruleUsed]
          ));
          DataModuleMain.TX.Commit;
        except
          DataModuleMain.TX.Rollback;
          raise;
        end;
      end;

      qP.Next;
    end;
    qP.Close;
  finally
    qP.Free; qO.Free; qCheck.Free;
  end;
end;

end.