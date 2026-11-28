unit utcDataUtilsU;

{$mode objfpc}{$H+}

interface

uses
    uDataUtilsU,
 Classes, SysUtils, DateUtils, fpcunit, testutils, testregistry;

type

 { TtcDataUtilsU }

 TtcDataUtilsU= class(TTestCase)
 protected
  procedure SetUp; override;
  procedure TearDown; override;
 published
  procedure Test_Try_DateTime_from_DateTimeSQL_sans_quotes;
 //Millisecondes dans les dates texte (SQLite)
 private
  procedure Verifie_Lecture( _sDT: String; _Attendu: String);
 published
  procedure Test_DateTimeSQL_sans_quotes;
  procedure Test_Lecture_millisecondes;
  procedure Test_Lecture_zero;
  procedure Test_DateTime_from_DateTime_ISO8601_sans_quotes;
  procedure Test_Aller_retour;
  procedure Test_Ordre_texte;
 end;

implementation

procedure TtcDataUtilsU.Test_Try_DateTime_from_DateTimeSQL_sans_quotes;
     procedure T( sDT: String;
                  Attendu_D, Attendu_M, Attendu_Y: Word;
                  Attendu_H, Attendu_N, Attendu_S, Attendu_MS: Word
                  );
     var
        dt: TDateTime;
        D, M, Y: Word;
        H, N, S, MS: Word;
     begin
          if not Try_DateTime_from_DateTimeSQL_sans_quotes( sDT, DT)
          then
              Fail('Echec de Try_DateTime_from_DateTimeSQL_sans_quotes');

          DecodeDate( dt, Y, M, D);
          if    (Attendu_D <> D)
             or (Attendu_M <> M)
             or (Attendu_Y <> Y)
          then
              Fail
                (
                Format
                  (
                  'Attendu: %d-%d-%d Obtenu: %d-%d-%d',
                  [Attendu_D, Attendu_M, Attendu_Y, D, M, Y]
                  )
                );

          DecodeTime( dt, H, N, S, MS);
          if    (Attendu_H  <> H )
             or (Attendu_N  <> N )
             or (Attendu_S  <> S )
             or (Attendu_MS <> MS)
          then
              Fail
                (
                Format
                  (
                  'Attendu: %d:%d:%d.%d Obtenu: %d:%d:%d.%d',
                  [Attendu_H, Attendu_N, Attendu_S, Attendu_MS, H, N, S, MS]
                  )
                );

     end;
begin
     T('2024-01-19 10:42:50.503', 19,1,2024,10,42,50,503);
     T('2024-01-19 10:42:50'    , 19,1,2024,10,42,50,  0);
     T('2024-01-19 '            , 19,1,2024, 0, 0, 0,  0);
     T('2024-01-19'             , 19,1,2024, 0, 0, 0,  0);
end;

//texte de comparaison, à la milliseconde
function sDT( _D: TDateTime): String;
begin
     Result:= FormatDateTime( 'yyyy-mm-dd hh:nn:ss.zzz', _D);
end;

procedure TtcDataUtilsU.Test_DateTimeSQL_sans_quotes;
begin
     AssertEquals( 'avec ms'    , '2026-11-28 10:15:23.456', DateTimeSQL_sans_quotes( EncodeDateTime( 2026, 11, 28, 10, 15, 23, 456)));
     AssertEquals( '0 ms'       , '2026-11-28 10:15:23.000', DateTimeSQL_sans_quotes( EncodeDateTime( 2026, 11, 28, 10, 15, 23,   0)));
     AssertEquals( 'minuit'     , '2026-11-01 00:00:00.000', DateTimeSQL_sans_quotes( EncodeDate    ( 2026, 11,  1)));
     AssertEquals( 'fin de mois', '2026-11-30 23:59:59.999', DateTimeSQL_sans_quotes( EndOfTheMonth ( EncodeDate( 2026, 11, 15))));
     AssertEquals( 'tick audio' , '1899-12-30 00:01:23.456', DateTimeSQL_sans_quotes( 83.456/SecsPerDay));
end;

//vérifie les deux lecteurs sur la même chaîne
procedure TtcDataUtilsU.Verifie_Lecture( _sDT: String; _Attendu: String);
var
   D: TDateTime;
begin
     AssertTrue( 'Try_ échoue sur "'+_sDT+'"', Try_DateTime_from_DateTimeSQL_sans_quotes( _sDT, D));
     AssertEquals( 'Try_ sur "'+_sDT+'"'   , _Attendu, sDT( D));
     AssertEquals( 'TimeSep sur "'+_sDT+'"', _Attendu, sDT( DateTime_from_DateTimeSQL_sans_quotes( _sDT)));
end;

procedure TtcDataUtilsU.Test_Lecture_millisecondes;
begin
     Verifie_Lecture( '2026-11-28 10:15:23'       , '2026-11-28 10:15:23.000');
     Verifie_Lecture( '2026-11-28 10:15:23.456'   , '2026-11-28 10:15:23.456');
     Verifie_Lecture( '2026-11-28 10:15:23.000'   , '2026-11-28 10:15:23.000');
     Verifie_Lecture( '2026-11-28 10:15:23.5'     , '2026-11-28 10:15:23.500');
     Verifie_Lecture( '2026-11-28 10:15:23.456789', '2026-11-28 10:15:23.456'); //microsecondes PostgreSQL
     Verifie_Lecture( '1899-12-30 00:01:23'       , '1899-12-30 00:01:23.000');
     Verifie_Lecture( '1899-12-30 00:01:23.456'   , '1899-12-30 00:01:23.456');
end;

procedure TtcDataUtilsU.Test_Lecture_zero;
var
   D: TDateTime;
begin
     AssertTrue( 'Try_ ancien'  , Try_DateTime_from_DateTimeSQL_sans_quotes( '0000-00-00 00:00:00'    , D));
     AssertTrue( 'Try_ ancien = 0', 0 = D);
     AssertTrue( 'Try_ nouveau' , Try_DateTime_from_DateTimeSQL_sans_quotes( '0000-00-00 00:00:00.000', D));
     AssertTrue( 'Try_ nouveau = 0', 0 = D);
     AssertTrue( 'TimeSep ancien' , 0 = DateTime_from_DateTimeSQL_sans_quotes( '0000-00-00 00:00:00'    ));
     AssertTrue( 'TimeSep nouveau', 0 = DateTime_from_DateTimeSQL_sans_quotes( '0000-00-00 00:00:00.000'));
     AssertTrue( 'TimeSep vide'   , 0 = DateTime_from_DateTimeSQL_sans_quotes( ''));
end;

procedure TtcDataUtilsU.Test_DateTime_from_DateTime_ISO8601_sans_quotes;
begin
     AssertEquals( 'ISO ancien', '2026-11-28 10:15:23.000', sDT( DateTime_from_DateTime_ISO8601_sans_quotes( '2026-11-28T10:15:23'    )));
     AssertEquals( 'ISO ms'    , '2026-11-28 10:15:23.456', sDT( DateTime_from_DateTime_ISO8601_sans_quotes( '2026-11-28T10:15:23.456')));
end;

//écriture puis relecture de valeurs aléatoires : dates sur 55 ans et ticks de 0 à 2 h
procedure TtcDataUtilsU.Test_Aller_retour;
var
   i: Integer;
   D, Lu: TDateTime;
   s: String;
begin
     RandSeed:= 42;
     for i:= 1 to 200000
     do
       begin
       if i mod 2 = 0
       then
           D:= Random * 7200 / SecsPerDay
       else
           D:= EncodeDate( 1990, 1, 1) + Random * 20000;
       s:= DateTimeSQL_sans_quotes( D);
       AssertTrue( 'Try_ échoue sur '+s, Try_DateTime_from_DateTimeSQL_sans_quotes( s, Lu));
       AssertEquals( 'Try_'   , s, DateTimeSQL_sans_quotes( Lu));
       AssertEquals( 'TimeSep', s, DateTimeSQL_sans_quotes( DateTime_from_DateTimeSQL_sans_quotes( s)));
       end;
end;

//SQLite compare les dates texte comme des chaînes
procedure TtcDataUtilsU.Test_Ordre_texte;
var
   sFin_mois: String;
begin
     AssertTrue( 'ss < ss.zzz'  , '2026-11-28 10:15:23'     < '2026-11-28 10:15:23.456');
     AssertTrue( 'ss.zzz < ss+1', '2026-11-28 10:15:23.456' < '2026-11-28 10:15:24'    );

     //jsCompta TpoolFacture.Charge_Mois : la dernière seconde du mois est incluse
     sFin_mois:= DateTimeSQL_sans_quotes( EndOfTheMonth( EncodeDate( 2026, 11, 15)));
     AssertTrue( 'fin de mois incluse', '2026-11-30 23:59:59.5' <= sFin_mois);
end;

procedure TtcDataUtilsU.SetUp;
begin

end;

procedure TtcDataUtilsU.TearDown;
begin

end;

initialization

 RegisterTest(TtcDataUtilsU);
end.

