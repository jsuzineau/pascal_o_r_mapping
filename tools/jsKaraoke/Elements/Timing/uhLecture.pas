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
//À l'arrêt et en pause, le temps est figé : la lecture repart de cette position.

interface

uses
    ublTexte,
    ublTiming,
    upoolTiming,
    uhMorceaux,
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
    FTemps_fige: TDateTime; //position à l'arrêt, valable si Fige
    Fige: Boolean;
    procedure Fige_Temps;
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
  //Morceaux
  private
    FMorceaux: ThMorceaux;
  public
    property Morceaux: ThMorceaux read FMorceaux;
  //Déplacement dans toute la durée
  private
    FDuree: TDateTime;
    procedure Charge;
    procedure Enleve_Supprimes;
    procedure Duree_from_slTiming;
    procedure Cherche( _t: TDateTime; out _bl, _blPrecedent: TblTiming);
  public
    property Duree: TDateTime read FDuree; //tick du dernier timing
    procedure Initialise;
    procedure Reinitialise; //autre fichier audio ou timings effacés
    procedure Va_a( _t: TDateTime);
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
  private
    FEnregistrement: Boolean;
  public
    property Enregistrement: Boolean read FEnregistrement;
    procedure Enregistrement_Demarre;
    procedure Enregistre( _blTexte: TblTexte);
  //Notification
  public
    OnPlace : TLecture_Place_Event;
    OnCharge: TNotifyEvent; //Duree et Morceaux relus
  private
    procedure Notifie_Charge;
  end;

implementation

{ ThLecture }

constructor ThLecture.Create;
begin
     inherited Create;
     FStart:= Now;
     FTemps_fige:= 0;
     Fige:= True;
     FDuree:= 0;
     FEnregistrement:= False;
     slTiming:= TslTiming.Create( ClassName+'.slTiming');
     FMorceaux:= ThMorceaux.Create;
     I:= nil;
     FblPlay    := nil;
     FblPlay_old:= nil;
     OnPlace := nil;
     OnCharge:= nil;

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
     FreeAndNil( FMorceaux);
     FreeAndNil( slTiming);
     inherited;
end;

function ThLecture.Temps: TDateTime;
begin
     if Fige
     then
         Result:= FTemps_fige
     else
         Result:= Now - FStart;
end;

procedure ThLecture.Fige_Temps;
begin
     FTemps_fige:= Temps;
     Fige:= True;
end;

procedure ThLecture.Recale( _t: TDateTime);
begin
     FStart:= Now - _t;
     FTemps_fige:= _t;
end;

//_Delta s'ajoute à Start, donc se retranche du temps courant
procedure ThLecture.Decale( _Delta: TDateTime);
var
   NouveauTemps: TDateTime;
begin
     NouveauTemps:= Temps - _Delta;
     if NouveauTemps < 0
     then
         NouveauTemps:= 0;
     Recale( NouveauTemps);
end;

procedure ThLecture.Charge;
begin
     FreeAndNil( I);
     poolTiming.Charge_Fichier_Audio( slTiming);
     poolTiming.TrierListe( slTiming);
     Duree_from_slTiming;
     Morceaux.Charge( slTiming);
     Notifie_Charge;
end;

procedure ThLecture.Notifie_Charge;
begin
     if Assigned( OnCharge)
     then
         OnCharge( Self);
end;

//les timings supprimés depuis le chargement ne sont plus dans le filtre du pool
//(comparaison de pointeurs seulement, l'objet peut être détruit)
procedure ThLecture.Enleve_Supprimes;
var
   iTiming: Integer;
begin
     FreeAndNil( I);
     for iTiming:= slTiming.Count-1 downto 0
     do
       if -1 = poolTiming.slFiltre.IndexOfObject( slTiming.Objects[ iTiming])
       then
           slTiming.Delete( iTiming);
     Duree_from_slTiming;
end;

procedure ThLecture.Duree_from_slTiming;
var
   iTiming: Integer;
   bl: TblTiming;
begin
     FDuree:= 0;
     for iTiming:= 0 to slTiming.Count-1
     do
       begin
       bl:= blTiming_from_sl( slTiming, iTiming);
       if Assigned( bl) and (bl.t > FDuree)
       then
           FDuree:= bl.t;
       end;
end;

//_bl: dernier timing atteint à _t, _blPrecedent: celui d'avant.
//FblPlay devient le prochain timing à atteindre.
procedure ThLecture.Cherche( _t: TDateTime; out _bl, _blPrecedent: TblTiming);
begin
     _bl         := nil;
     _blPrecedent:= nil;
     FreeAndNil( I);
     FblPlay    := nil;
     FblPlay_old:= nil;
     I:= slTiming.Iterateur;
     Suivant;
     while Assigned( FblPlay) and (FblPlay.t <= _t)
     do
       begin
       _blPrecedent:= _bl;
       _bl         := FblPlay;
       Suivant;
       end;
end;

procedure ThLecture.Initialise;
begin
     if FEnregistrement
     then
         exit;
     Charge;
     Va_a( Temps);
end;

procedure ThLecture.Reinitialise;
begin
     t.Enabled:= False;
     FEnregistrement:= False;
     Fige:= True;
     FTemps_fige:= 0;
     Initialise;
end;

//se place à _t et affiche le texte correspondant,
//la lecture continue de là si elle est en cours
procedure ThLecture.Va_a( _t: TDateTime);
var
   bl, blPrecedent: TblTiming;
begin
     Recale( _t);
     if FEnregistrement
     then
         exit;

     Enleve_Supprimes;
     Cherche( _t, bl, blPrecedent);
     if nil = bl
     then
         bl:= FblPlay; //avant le premier tick, on montre le premier texte
     if Assigned( bl) and Assigned( OnPlace)
     then
         OnPlace( bl, blPrecedent);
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
         Fige_Temps;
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

//lecture à partir de la position courante,
//depuis le début si on est à la fin ou si on sort d'un enregistrement
procedure ThLecture.Demarre;
var
   Depuis: TDateTime;
begin
     Charge;
     Depuis:= Temps;
     if FEnregistrement or (Depuis >= Duree)
     then
         Depuis:= 0;
     FEnregistrement:= False;
     Fige:= False;
     t.Enabled:= True;
     Va_a( Depuis);
end;

procedure ThLecture.Pause_Continue;
begin
     if FEnregistrement
     then
         exit;

     if En_cours
     then
         begin
         t.Enabled:= False;
         Fige_Temps;
         end
     else
         Demarre;
end;

//les anciens timings du fichier audio sont à effacer avant (poolTiming.Vide_Fichier_Audio)
procedure ThLecture.Enregistrement_Demarre;
begin
     t.Enabled:= False;
     FreeAndNil( I);
     FblPlay    := nil;
     FblPlay_old:= nil;
     slTiming.Clear;
     Morceaux.Vide;
     FDuree:= 0;
     FEnregistrement:= True;
     Fige:= False;
     FStart:= Now;
     Notifie_Charge;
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
