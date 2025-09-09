unit uUtils;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils;

type
  // Use Lazarus/FPC's TStringArray if available; otherwise this typedef is compatible.
  // If your RTL already defines TStringArray, this acts as an alias via "type ... = array of string;"
  // but since other units reference TStringArray directly, we avoid conflicts by not redefining when present.
  // In FPC, TStringArray is usually declared in Types, but we keep this for portability.
  // Uncomment if your compiler complains about unknown identifier:
  // TStringArray = array of string;

function NormalizePhone(const S: string): string;
function ParseCSVLine(const Line: string): TStringArray;
function ReadAllText(const FilePath: string): string;

implementation

function NormalizePhone(const S: string): string;
var
  i: Integer;
  digits: string;
begin
  // Keep digits only
  digits := '';
  for i := 1 to Length(S) do
    if S[i] in ['0'..'9'] then digits += S[i];
  // Basic Kenya normalization: ensure leading 254
  if (Length(digits) >= 9) and (LeftStr(digits, 3) <> '254') then
  begin
    if LeftStr(digits, 1) = '0' then
      digits := '254' + Copy(digits, 2, MaxInt)
    else
      digits := '254' + digits;
  end;
  Result := digits;
end;

procedure AppendField(var Arr: TStringArray; const Value: string);
var
  n: SizeInt;
begin
  n := Length(Arr);
  SetLength(Arr, n + 1);
  Arr[n] := Value;
end;

function ParseCSVLine(const Line: string): TStringArray;
var
  i: Integer;
  inQuotes: Boolean;
  field: string;
  ch: Char;
begin
  SetLength(Result, 0);
  field := '';
  inQuotes := False;
  i := 1;
  while i <= Length(Line) do
  begin
    ch := Line[i];
    if ch = '"' then
    begin
      if inQuotes and (i < Length(Line)) and (Line[i+1] = '"') then
      begin
        field += '"'; // escaped quote
        Inc(i);
      end
      else
        inQuotes := not inQuotes;
    end
    else if (ch = ',') and (not inQuotes) then
    begin
      AppendField(Result, field);
      field := '';
    end
    else
      field += ch;
    Inc(i);
  end;
  AppendField(Result, field);
end;

function ReadAllText(const FilePath: string): string;
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FilePath);
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

end.