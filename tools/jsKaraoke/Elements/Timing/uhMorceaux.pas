unit uhMorceaux;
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

//Table des matières (h pour Handler).
//Un morceau commence au tick d'un timing dont le texte français
//est un titre numéroté, par exemple "27. Respiration" ou "III Pentagramme".

interface

uses
    ublTexte,
    ublTiming,
 Classes, SysUtils;

type
 TMorceau
 =
  record
    t    : TDateTime;
    Titre: String;
  end;

 { ThMorceaux }

 ThMorceaux
 =
  class
  //Items, par temps croissant
  private
    FItems: array of TMorceau;
    function GetItem( _i: Integer): TMorceau;
    procedure Ajoute( _bl: TblTiming);
  public
    property Items[ _i: Integer]: TMorceau read GetItem; default;
    function Count: Integer;
    procedure Vide;
    procedure Charge( _slTiming: TslTiming); //_slTiming trié par temps
    procedure To_Strings( _s: TStrings); //lignes d'une liste déroulante
  //Recherche
  public
    function Index_from_t    ( _t: TDateTime): Integer; //-1 si aucun morceau
    function Precedent_from_t( _t: TDateTime): Integer;
  end;

function Est_Titre_de_morceau( _S: String): Boolean;

implementation

const
     Tolerance          = 1/MSecsPerDay; //arrondis de Now - Start
     Precedent_secondes = 2;

//des chiffres suivis d'un point, ou des chiffres romains suivis d'une espace
function Est_Titre_de_morceau( _S: String): Boolean;
  function Commence_par( _Chiffres: TSysCharSet; _Separateur: Char): Boolean;
  var
     i: Integer;
  begin
       i:= 1;
       while (i <= Length( _S)) and (_S[i] in _Chiffres)
       do
         Inc( i);
       Result:= (i > 1) and (i < Length( _S)) and (_S[i] = _Separateur);
  end;
begin
     _S:= Trim( _S);
     Result:=    Commence_par( ['0'..'9']     , '.')
              or Commence_par( ['I', 'V', 'X'], ' ');
end;

{ ThMorceaux }

function ThMorceaux.GetItem( _i: Integer): TMorceau;
begin
     Result:= FItems[ _i];
end;

function ThMorceaux.Count: Integer;
begin
     Result:= Length( FItems);
end;

procedure ThMorceaux.Vide;
begin
     FItems:= nil;
end;

procedure ThMorceaux.Ajoute( _bl: TblTiming);
var
   blTexte: TblTexte;
   i: Integer;
begin
     if not (_bl.Texte_bl is TblTexte)
     then
         exit;
     blTexte:= TblTexte( _bl.Texte_bl);
     if not Est_Titre_de_morceau( blTexte.Francais)
     then
         exit;
     i:= Length( FItems);
     SetLength( FItems, i+1);
     FItems[i].t    := _bl.t;
     FItems[i].Titre:= Trim( blTexte.Francais);
end;

procedure ThMorceaux.Charge( _slTiming: TslTiming);
var
   i: Integer;
   bl: TblTiming;
begin
     Vide;
     for i:= 0 to _slTiming.Count-1
     do
       begin
       bl:= blTiming_from_sl( _slTiming, i);
       if Assigned( bl)
       then
           Ajoute( bl);
       end;
end;

procedure ThMorceaux.To_Strings( _s: TStrings);
var
   i: Integer;
begin
     _s.BeginUpdate;
     try
        _s.Clear;
        for i:= 0 to Count-1
        do
          _s.Add( FormatDateTime( 'hh:nn:ss', FItems[i].t)+'  '+FItems[i].Titre);
     finally
            _s.EndUpdate;
            end;
end;

//morceau en cours à _t, le premier si _t est avant son début
function ThMorceaux.Index_from_t( _t: TDateTime): Integer;
var
   i: Integer;
begin
     Result:= -1;
     for i:= 0 to Count-1
     do
       if (0 = i) or (FItems[i].t <= _t + Tolerance)
       then
           Result:= i;
end;

//début du morceau en cours, ou morceau d'avant si on est déjà à son début
function ThMorceaux.Precedent_from_t( _t: TDateTime): Integer;
begin
     Result:= Index_from_t( _t);
     if (Result > 0) and (_t - FItems[ Result].t < Precedent_secondes / SecsPerDay)
     then
         Dec( Result);
end;

end.
