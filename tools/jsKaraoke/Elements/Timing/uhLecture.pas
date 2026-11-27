unit uhLecture;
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

//Moteur de lecture des timings (h pour Handler).
//Parcourt les timings triés et notifie OnPlace quand le temps courant
//atteint le tick d'un timing.
//La source de temps est l'horloge système (Now - Start), utilisée en
//session Zoom où l'audio est joué sur un autre ordinateur.
//Temps et Recale sont virtuelles pour pouvoir brancher plus tard une
//source de temps audio (position de lecture uos).

interface

uses
    ublTexte,
    ublTiming,
    upoolTiming,
 Classes, SysUtils, ExtCtrls;

type
 TLecture_Place_Event= procedure( _bl, _blOld: TblTiming) of object;

 { ThLecture }

 ThLecture
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Source de temps
  private
    FStart: TDateTime;
  public
    property Start: TDateTime read FStart;
    function  Temps: TDateTime; virtual;
    procedure Recale( _t: TDateTime); virtual;
    procedure Decale( _Delta: TDateTime);
  //Parcours des timings
  private
    slTiming: TslTiming;
    I: TIterateur_Timing;
    FblPlay    : TblTiming;
    FblPlay_old: TblTiming;
    procedure Suivant;
    procedure Place;
  public
    property blPlay    : TblTiming read FblPlay;
    property blPlay_old: TblTiming read FblPlay_old;
    procedure Initialise( _bl: TblTiming);
  //Timer
  private
    t: TTimer;
    procedure tOnTimer( Sender: TObject);
    function GetEn_cours: Boolean;
  public
    property En_cours: Boolean read GetEn_cours;
    procedure Demarre;
    procedure Pause_Continue;
  //Enregistrement
  public
    procedure Enregistrement_Demarre;
    procedure Enregistre( _blTexte: TblTexte);
  //Notification
  public
    OnPlace: TLecture_Place_Event;
  end;

implementation

{ ThLecture }

constructor ThLecture.Create;
begin
     inherited Create;
     FStart:= Now;
     slTiming:= TslTiming.Create( ClassName+'.slTiming');
     I:= nil;
     FblPlay    := nil;
     FblPlay_old:= nil;
     OnPlace:= nil;

     t:= TTimer.Create( nil);
     t.Enabled := False;
     t.Interval:= 100;
     t.OnTimer := @tOnTimer;
end;

destructor ThLecture.Destroy;
begin
     t.Enabled:= False;
     FreeAndNil( t);
     FreeAndNil( I);
     FreeAndNil( slTiming);
     inherited;
end;

function ThLecture.Temps: TDateTime;
begin
     Result:= Now - FStart;
end;

procedure ThLecture.Recale( _t: TDateTime);
begin
     FStart:= Now - _t;
end;

procedure ThLecture.Decale( _Delta: TDateTime);
begin
     FStart:= FStart + _Delta;
end;

procedure ThLecture.Initialise( _bl: TblTiming);
begin
     FblPlay    := _bl;
     FblPlay_old:= nil;
end;

procedure ThLecture.Suivant;
begin
     if Assigned( I) and I.Continuer
     then
         begin
         FblPlay_old:= FblPlay;
         I.not_Suivant( FblPlay);
         end
     else
         begin
         t.Enabled:= False;
         FreeAndNil( I);
         FblPlay:= nil;
         end;
end;

procedure ThLecture.Place;
begin
     if Assigned( OnPlace)
     then
         OnPlace( FblPlay, FblPlay_old);
     Suivant;
end;

procedure ThLecture.tOnTimer( Sender: TObject);
begin
     if nil = FblPlay
     then
         Suivant;

     if nil = FblPlay
     then
         exit;

     if Temps >= FblPlay.t
     then
         Place;
end;

function ThLecture.GetEn_cours: Boolean;
begin
     Result:= t.Enabled;
end;

procedure ThLecture.Demarre;
begin
     FreeAndNil( I);
     poolTiming.ToutCharger( slTiming);
     poolTiming.TrierListe( slTiming);
     I:= slTiming.Iterateur;
     FblPlay    := nil;
     FblPlay_old:= nil;
     FStart:= Now;
     t.Enabled:= True;
end;

procedure ThLecture.Pause_Continue;
begin
     t.Enabled:= not t.Enabled;
end;

procedure ThLecture.Enregistrement_Demarre;
begin
     t.Enabled:= False;
     FreeAndNil( I);
     FblPlay    := nil;
     FblPlay_old:= nil;
     FStart:= Now;
     poolTiming.Vider_table;
end;

procedure ThLecture.Enregistre( _blTexte: TblTexte);
var
   blTiming: TblTiming;
  function Match( _bl: TblTiming): Boolean;
  begin
       Result:= Assigned( _bl) and (_bl.Texte_id = _blTexte.id);
  end;
  function blTiming_from_Texte: TblTiming;
  begin
       Result:= FblPlay;
       if Match( Result)
       then
           exit;

       Result:= FblPlay_old;
       if Match( Result)
       then
           exit;

       Result:= poolTiming.Nouveau;
       Result.Texte_id:= _blTexte.id;
  end;
begin
     if nil = _blTexte
     then
         exit;

     blTiming:= blTiming_from_Texte;
     blTiming.t:= Temps;
     blTiming.Save_to_database;
end;

end.
