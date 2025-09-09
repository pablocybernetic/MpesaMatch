program MpesaMatch;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, uMainForm, uData;

{$R *.res}

begin
  RequireDerivedFormResource := False; // we'll build UI in code (no .lfm)
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'MpesaMatch';
  Application.CreateForm(TDataModuleMain, DataModuleMain);
  Application.CreateForm(TFormMain, FormMain);
  Application.Run;
end.