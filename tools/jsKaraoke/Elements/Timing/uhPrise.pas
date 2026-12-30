unit uhPrise;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2026 Jean SUZINEAU - MARS42                                       |
                                                                                |
    This program is free software: you can redistribute it and/or modify        |
    it under the terms of the GNU Lesser General Public License as published by |
    the Free Software Foundation, either version 3 of the License, or           |
    (at your option) any later version.                                         |
                                                                                |
    This program is distributed in the hope that it will be useful,             |
    but WITHOUT ANY WARRANTY; without even the implied warranty of              |
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the               |
    GNU Lesser General Public License for more details.                         |
                                                                                |
    You should have received a copy of the GNU Lesser General Public License    |
    along with this program.  If not, see <http://www.gnu.org/licenses/>.       |
                                                                                |
|                                                                               }

{$mode objfpc}{$H+}

//Prise : enregistrement des timings pendant l'écoute (h pour Handler).
//Les nouveaux timings sont sauvés au fur et à mesure. À l'arrêt, ils
//remplacent les anciens du passage réenregistré, ou sont abandonnés.
//Les temps passés en paramètre sont en secondes.

interface

uses
    uBatpro_StringList,
    ublTexte,
    ublTiming,
    upoolTiming,
 Classes, SysUtils;

type

 { ThPrise }

 ThPrise
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Prise en cours
  private
    FEn_cours: Boolean;
    Debut: TDateTime;
    slNouveaux: TslTiming;
  public
    property En_cours: Boolean read FEn_cours;
    procedure Demarre( _t: Double);
    function  Ajoute( _blTexte: TblTexte; _t: Double): TblTiming;
    function  Count: Integer;
  //Fin de la prise
  private
    slAnciens: TslTiming;
    function A_remplacer( _bl: TblTiming; _Fin: TDateTime): Boolean;
  public
    function  Arrete( _t: Double): Integer; //nombre d'anciens timings à remplacer
    procedure Termine( _Garde: Boolean);
  end;

implementation

{ ThPrise }

constructor ThPrise.Create;
begin
     inherited Create;
     FEn_cours:= False;
     Debut:= 0;
     slNouveaux:= TslTiming.Create( ClassName+'.slNouveaux');
     slAnciens := TslTiming.Create( ClassName+'.slAnciens' );
end;

destructor ThPrise.Destroy;
begin
     FreeAndNil( slNouveaux);
     FreeAndNil( slAnciens );
     inherited;
end;

procedure ThPrise.Demarre( _t: Double);
begin
     slNouveaux.Clear;
     slAnciens .Clear;
     Debut:= _t / SecsPerDay;
     FEn_cours:= True;
end;

function ThPrise.Count: Integer;
begin
     Result:= slNouveaux.Count;
end;

function ThPrise.Ajoute( _blTexte: TblTexte; _t: Double): TblTiming;
begin
     Result:= poolTiming.Nouveau;
     if nil = Result
     then
         exit;
     Result.Texte_id:= _blTexte.id;
     Result.t:= _t / SecsPerDay;
     Result.Save_to_database;
     slNouveaux.AddObject( Result.sCle, Result);
end;

//les anciens timings jusqu'au dernier nouveau, et au-delà jusqu'à l'arrêt
//seulement ceux du même texte : les phrases suivantes n'ont pas été refaites
function ThPrise.A_remplacer( _bl: TblTiming; _Fin: TDateTime): Boolean;
var
   Dernier: TblTiming;
begin
     Dernier:= blTiming_from_sl( slNouveaux, slNouveaux.Count-1);
     Result:=     (_bl.t >= Debut)
              and (_bl.t <= _Fin )
              and ((_bl.t <= Dernier.t) or (_bl.Texte_id = Dernier.Texte_id));
end;

function ThPrise.Arrete( _t: Double): Integer;
var
   i: Integer;
   bl: TblTiming;
begin
     FEn_cours:= False;
     slAnciens.Clear;
     if slNouveaux.Count > 0
     then
         for i:= 0 to poolTiming.slFiltre.Count-1
         do
           begin
           bl:= blTiming_from_sl( poolTiming.slFiltre, i);
           if (nil = bl) or (-1 <> slNouveaux.IndexOfObject( bl))
           then
               continue;
           if A_remplacer( bl, _t / SecsPerDay)
           then
               slAnciens.AddObject( bl.sCle, bl);
           end;
     Result:= slAnciens.Count;
end;

procedure ThPrise.Termine( _Garde: Boolean);
begin
     if _Garde
     then
         poolTiming.Supprime_Liste( slAnciens)
     else
         poolTiming.Supprime_Liste( slNouveaux);
     slNouveaux.Clear;
     slAnciens .Clear;
end;

end.
