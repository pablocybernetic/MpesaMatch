unit uMainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, StdCtrls, Grids,
  ExtCtrls, Math;

type

  { TFormMain }

  TFormMain = class(TForm)
  private
    Page: TPageControl;
    TabImport, TabMatch, TabReports: TTabSheet;

    // Import controls
    BtnImportMpesa, BtnImportOrders: TButton;
    LabelMpesa, LabelOrders: TLabel;

    // Match controls
    BtnRunMatch: TButton;
    CbRequirePhone: TCheckBox;
    EdTolerance: TEdit;
    LabelTol: TLabel;
    GridMatches: TStringGrid;

    // Reports controls
    BtnExportUnmatched: TButton;
    SaveDialog: TSaveDialog;

    procedure CreateUI;
    procedure OnImportMpesa(Sender: TObject);
    procedure OnImportOrders(Sender: TObject);
    procedure OnRunMatch(Sender: TObject);
    procedure OnExportUnmatched(Sender: TObject);
  public
    procedure AfterConstruction; override;
  end;

var
  FormMain: TFormMain;

implementation

uses
  uImporters, uMatcher, uData, uUtils; // ✅ uUtils added here

procedure TFormMain.CreateUI;
begin
  Caption := 'MpesaMatch – Offline Payments Reconciler';
  Width := 980;
  Height := 640;

  Page := TPageControl.Create(Self);
  Page.Parent := Self;
  Page.Align := alClient;

  TabImport := TTabSheet.Create(Self);
  TabImport.Caption := 'Import';
  TabImport.PageControl := Page;

  TabMatch := TTabSheet.Create(Self);
  TabMatch.Caption := 'Match';
  TabMatch.PageControl := Page;

  TabReports := TTabSheet.Create(Self);
  TabReports.Caption := 'Reports';
  TabReports.PageControl := Page;

  // Import tab
  LabelMpesa := TLabel.Create(Self);
  LabelMpesa.Parent := TabImport;
  LabelMpesa.Top := 24; LabelMpesa.Left := 24;
  LabelMpesa.Caption := 'Import M-PESA CSV (sample columns: ref,amount,phone,name,tx_time)';

  BtnImportMpesa := TButton.Create(Self);
  BtnImportMpesa.Parent := TabImport;
  BtnImportMpesa.Top := 50; BtnImportMpesa.Left := 24; BtnImportMpesa.Width := 240;
  BtnImportMpesa.Caption := 'Choose M-PESA CSV…';
  BtnImportMpesa.OnClick := @OnImportMpesa;

  LabelOrders := TLabel.Create(Self);
  LabelOrders.Parent := TabImport;
  LabelOrders.Top := 120; LabelOrders.Left := 24;
  LabelOrders.Caption := 'Import Orders CSV (source,order_no,phone,amount_due,order_time)';

  BtnImportOrders := TButton.Create(Self);
  BtnImportOrders.Parent := TabImport;
  BtnImportOrders.Top := 146; BtnImportOrders.Left := 24; BtnImportOrders.Width := 240;
  BtnImportOrders.Caption := 'Choose Orders CSV…';
  BtnImportOrders.OnClick := @OnImportOrders;

  // Match tab
  CbRequirePhone := TCheckBox.Create(Self);
  CbRequirePhone.Parent := TabMatch;
  CbRequirePhone.Caption := 'Require phone match';
  CbRequirePhone.Checked := True;
  CbRequirePhone.Top := 24; CbRequirePhone.Left := 24;

  LabelTol := TLabel.Create(Self);
  LabelTol.Parent := TabMatch;
  LabelTol.Caption := 'Amount tolerance:';
  LabelTol.Top := 24; LabelTol.Left := 200;

  EdTolerance := TEdit.Create(Self);
  EdTolerance.Parent := TabMatch;
  EdTolerance.Top := 20; EdTolerance.Left := 320; EdTolerance.Width := 80;
  EdTolerance.Text := '0.00';

  BtnRunMatch := TButton.Create(Self);
  BtnRunMatch.Parent := TabMatch;
  BtnRunMatch.Caption := 'Run Matching';
  BtnRunMatch.Top := 18; BtnRunMatch.Left := 420; BtnRunMatch.OnClick := @OnRunMatch;

  GridMatches := TStringGrid.Create(Self);
  GridMatches.Parent := TabMatch;
  GridMatches.Align := alBottom;
  GridMatches.Height := TabMatch.ClientHeight - 80;
  GridMatches.FixedCols := 0;
  GridMatches.ColCount := 6;
  GridMatches.RowCount := 2;
  GridMatches.Cells[0,0] := 'payment_id';
  GridMatches.Cells[1,0] := 'order_id';
  GridMatches.Cells[2,0] := 'confidence';
  GridMatches.Cells[3,0] := 'rule_used';
  GridMatches.Cells[4,0] := 'payer_phone';
  GridMatches.Cells[5,0] := 'order_phone';

  // Reports tab
  BtnExportUnmatched := TButton.Create(Self);
  BtnExportUnmatched.Parent := TabReports;
  BtnExportUnmatched.Caption := 'Export Unmatched to CSV…';
  BtnExportUnmatched.Top := 24; BtnExportUnmatched.Left := 24;
  BtnExportUnmatched.OnClick := @OnExportUnmatched;

  SaveDialog := TSaveDialog.Create(Self);
  SaveDialog.Filter := 'CSV files|*.csv|All files|*.*';
  SaveDialog.DefaultExt := 'csv';
end;

procedure TFormMain.AfterConstruction;
begin
  inherited AfterConstruction;
  CreateUI;
end;

procedure TFormMain.OnImportMpesa(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Filter := 'CSV files|*.csv|All files|*.*';
    if dlg.Execute then
    begin
      ImportMpesaCSV(dlg.FileName);
      MessageDlg('Import complete', mtInformation, [mbOK], 0);
    end;
  finally
    dlg.Free;
  end;
end;

procedure TFormMain.OnImportOrders(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Filter := 'CSV files|*.csv|All files|*.*';
    if dlg.Execute then
    begin
      ImportOrdersCSV(dlg.FileName);
      MessageDlg('Import complete', mtInformation, [mbOK], 0);
    end;
  finally
    dlg.Free;
  end;
end;

procedure TFormMain.OnRunMatch(Sender: TObject);
var
  tol: Double;
  csv: string;
  lines: TStringList;
  i: Integer;
  cols: TStringArray;
begin
  tol := StrToFloatDef(EdTolerance.Text, 0);
  RunMatching(CbRequirePhone.Checked, tol);

  // Refresh grid with latest matches (simple view)
  csv := DataModuleMain.QueryToCSV(
    'SELECT m.payment_id, m.order_id, m.confidence, m.rule_used,' +
    '(SELECT payer_phone FROM payments WHERE id=m.payment_id) as pay_phone,' +
    '(SELECT customer_phone FROM orders WHERE id=m.order_id) as ord_phone ' +
    'FROM matches m ORDER BY m.id DESC LIMIT 200'
  );
  lines := TStringList.Create;
  try
    lines.Text := csv;
    GridMatches.RowCount := Max(2, lines.Count);
    for i := 1 to lines.Count - 1 do
    begin
      cols := uUtils.ParseCSVLine(lines[i]);
      if Length(cols) >= 6 then
      begin
        GridMatches.Cells[0,i] := cols[0];
        GridMatches.Cells[1,i] := cols[1];
        GridMatches.Cells[2,i] := cols[2];
        GridMatches.Cells[3,i] := cols[3];
        GridMatches.Cells[4,i] := cols[4];
        GridMatches.Cells[5,i] := cols[5];
      end;
    end;
  finally
    lines.Free;
  end;
end;

procedure TFormMain.OnExportUnmatched(Sender: TObject);
var
  csv: string;
  fs: TextFile;
begin
  // Unmatched payments
  csv := DataModuleMain.QueryToCSV(
    'SELECT * FROM payments p WHERE NOT EXISTS (SELECT 1 FROM matches m WHERE m.payment_id=p.id)'
  );
  if SaveDialog.Execute then
  begin
    AssignFile(fs, SaveDialog.FileName);
    Rewrite(fs);
    Write(fs, csv);
    CloseFile(fs);
    MessageDlg('Exported to ' + SaveDialog.FileName, mtInformation, [mbOK], 0);
  end;
end;

end.

