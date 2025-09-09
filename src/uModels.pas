unit uModels;

{$mode objfpc}{$H+}

interface

type
  TPayment = record
    MpesaRef: string;
    Amount: Double;
    PayerPhone: string;
    PayerName: string;
    TxTime: string; // ISO8601
  end;

  TOrder = record
    Source: string;    // e.g., 'Shopify','CSV'
    OrderNo: string;
    CustomerPhone: string;
    AmountDue: Double;
    OrderTime: string; // ISO8601
  end;

implementation

end.