unit ufTiming_Preparation;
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

//Préparation des timings : réglage précis des ticks sur la forme d'onde
//du fichier audio, avec lecture locale.

interface

uses
    uClean,
    uEXE_INI,
    ublTiming,
    upoolTiming,
    udkTiming_display,
    uOnde,
    ucOnde,
    uhAudio,
    ufPlay,
 Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
 LCLType, ucDockableScrollbox;

type
 //timing et hauteur de police de son texte en 9:16
 TTexte_long
 =
  record
    bl: TblTiming;
    Hauteur_police: Integer;
  end;
 TTexte_long_array= array of TTexte_long;

 { TfTiming_Preparation }

 TfTiming_Preparation
 =
  class(TForm)
  bLecture: TButton;
  bOuvrir: TButton;
  bTexte_long: TButton;
  bTick_ici: TButton;
  cbCalage: TCheckBox;
  cbSmartphone: TCheckBox;
  dsbTiming: TDockableScrollbox;
  lAide: TLabel;
  lCorrection: TLabel;
  lFichier: TLabel;
  lPosition: TLabel;
  od: TOpenDialog;
  pOnde: TPanel;
  pTop: TPanel;
  sbOnde: TScrollBar;
  Splitter1: TSplitter;
  tPosition: TTimer;
  procedure bLectureClick(Sender: TObject);
  procedure bOuvrirClick(Sender: TObject);
  procedure bTexte_longClick(Sender: TObject);
  procedure bTick_iciClick(Sender: TObject);
  procedure cbSmartphoneChange(Sender: TObject);
  procedure dsbTimingSelect(Sender: TObject);
  procedure FormCreate(Sender: TObject);
  procedure FormDestroy(Sender: TObject);
  procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  procedure sbOndeScroll(Sender: TObject; ScrollCode: TScrollCode;
   var ScrollPos: Integer);
  procedure tPositionTimer(Sender: TObject);
  //Exécution
  public
    function Execute: Boolean;
  //Audio
  private
    hAudio: ThAudio;
    procedure Charge_Fichier( _NomFichier: String);
    procedure Lecture_Bascule;
    procedure Place_Curseur( _t: Double);
    procedure lPosition_from_Curseur;
  //Forme d'onde
  private
    cOnde: TcOnde;
    Onde: TOnde;
    Calcul: TOnde_Calcul;
    procedure Annule_Calcul;
    procedure Calcul_Fin( _Onde: TOnde; _sError: String);
    procedure cOndeClic( _t: Double);
    procedure cOndeVue_Change( Sender: TObject);
    procedure sbOnde_from_cOnde;
  //Correction de latence
  private
    tReference: Double; //attaque repérée sur l'onde, pour le calage au clavier
    procedure Cale( _t: Double);
    procedure lCorrection_from_Correction;
  //Sous-titrage : fPlay et la liste suivent le curseur
  private
    blCourant: TblTiming;
    Select_running: Boolean;
    procedure Suit_Timing;
    procedure Timing_from_t( _t: Double; out _bl, _blPrecedent: TblTiming);
    procedure dsbTiming_from_Courant;
  //Ticks
  private
    procedure Modifie_Tick( _bl: TblTiming; _t: Double);
    procedure cOndeTick_Deplace( _bl: TblTiming; _t: Double);
  //Configuration
  private
    function  Lit_Dernier_Fichier: String;
    procedure Ecrit_Dernier_Fichier( _NomFichier: String);
    function  Lit_Ajustement: Double;
    procedure Ecrit_Ajustement( _Ajustement: Double);
    function  Lit_Smartphone: Boolean;
    procedure Ecrit_Smartphone( _Smartphone: Boolean);
  //Format vidéo de fPlay
  private
    procedure fPlay_from_cbSmartphone;
  //Textes les plus longs : classés par hauteur de police croissante en 9:16
  private
    Textes_longs: TTexte_long_array;
    Textes_longs_Count: Integer; //nombre de timings au moment du classement
    Rang_texte_long: Integer;
    procedure Classe_Textes_longs;
    procedure Va_au_Timing( _bl: TblTiming);
  end;

function fTiming_Preparation: TfTiming_Preparation;

implementation

{$R *.lfm}

var
   FfTiming_Preparation: TfTiming_Preparation;

function fTiming_Preparation: TfTiming_Preparation;
begin
     Clean_Get( Result, FfTiming_Preparation, TfTiming_Preparation);
end;

function Format_Temps( _t: Double): String;
begin
     Result:= FormatDateTime( 'hh:nn:ss.zzz', _t / SecsPerDay);
end;

{ TfTiming_Preparation }

procedure TfTiming_Preparation.FormCreate(Sender: TObject);
begin
     hAudio:= ThAudio.Create;
     Onde:= nil;
     Calcul:= nil;
     tReference:= 0;
     blCourant:= nil;
     Select_running:= False;
     SetLength( Textes_longs, 0);
     Textes_longs_Count:= -1;
     Rang_texte_long:= -1;

     cOnde:= TcOnde.Create( Self);
     cOnde.Parent:= pOnde;
     cOnde.Align := alClient;
     cOnde.Echelle:= 0.02;
     cOnde.OnClic        := @cOndeClic;
     cOnde.OnTick_Deplace:= @cOndeTick_Deplace;
     cOnde.OnVue_Change  := @cOndeVue_Change;

     dsbTiming.Classe_dockable:= TdkTiming_display;
     dsbTiming.Classe_Elements:= TblTiming;
end;

procedure TfTiming_Preparation.FormDestroy(Sender: TObject);
begin
     tPosition.Enabled:= False;
     hAudio.Arrete;
     Annule_Calcul;
     cOnde.Onde:= nil;
     FreeAndNil( Onde);
     FreeAndNil( hAudio);
end;

function TfTiming_Preparation.Execute: Boolean;
var
   NomFichier: String;
begin
     poolTiming.ToutCharger;
     poolTiming.TrierFiltre;
     dsbTiming.sl:= poolTiming.slFiltre;
     cOnde.slTiming:= poolTiming.slFiltre;
     Textes_longs_Count:= -1; //classement à refaire
     Show;

     hAudio.Ajustement:= Lit_Ajustement;
     lCorrection_from_Correction;

     cbSmartphone.Checked:= Lit_Smartphone;
     fPlay_from_cbSmartphone; //au cas où Checked n'a pas changé

     NomFichier:= Lit_Dernier_Fichier;
     if FileExists( NomFichier)
     then
         Charge_Fichier( NomFichier);
     Result:= True;
end;

procedure TfTiming_Preparation.bOuvrirClick(Sender: TObject);
begin
     if '' <> hAudio.NomFichier
     then
         od.FileName:= hAudio.NomFichier;
     if od.Execute
     then
         Charge_Fichier( od.FileName);
end;

//chaque clic passe au texte suivant dans le classement
procedure TfTiming_Preparation.bTexte_longClick(Sender: TObject);
var
   Nb: Integer;
   T: TTexte_long;
begin
     if Textes_longs_Count <> poolTiming.slFiltre.Count
     then
         Classe_Textes_longs;
     Nb:= Length( Textes_longs);
     if 0 = Nb
     then
         exit;

     Rang_texte_long:= (Rang_texte_long + 1) mod Nb;
     T:= Textes_longs[Rang_texte_long];
     Va_au_Timing( T.bl);
     bTexte_long.Caption:= Format( 'Texte le plus long %d/%d : %d px',
                                   [Rang_texte_long+1, Nb, T.Hauteur_police]);
end;

//tri par insertion, à hauteur égale dans l'ordre des ticks
procedure TfTiming_Preparation.Classe_Textes_longs;
var
   i, j, Nb: Integer;
   T: TTexte_long;
  function Avant( const _a, _b: TTexte_long): Boolean;
  begin
       if _a.Hauteur_police <> _b.Hauteur_police
       then
           Result:= _a.Hauteur_police < _b.Hauteur_police
       else
           Result:= _a.bl.t < _b.bl.t;
  end;
begin
     SetLength( Textes_longs, poolTiming.slFiltre.Count);
     Nb:= 0;
     for i:= 0 to poolTiming.slFiltre.Count-1
     do
       begin
       T.bl:= blTiming_from_sl( poolTiming.slFiltre, i);
       if nil = T.bl
       then
           continue;
       T.Hauteur_police:= fPlay.Hauteur_police_pour( T.bl);
       j:= Nb;
       while (j > 0) and Avant( T, Textes_longs[j-1])
       do
         begin
         Textes_longs[j]:= Textes_longs[j-1];
         Dec( j);
         end;
       Textes_longs[j]:= T;
       Inc( Nb);
       end;
     SetLength( Textes_longs, Nb);
     Textes_longs_Count:= poolTiming.slFiltre.Count;
     Rang_texte_long:= -1;
end;

//place le curseur sur le tick de _bl et le sélectionne dans la liste
procedure TfTiming_Preparation.Va_au_Timing( _bl: TblTiming);
begin
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        dsbTiming.Index:= poolTiming.slFiltre.IndexOfObject( _bl);
     finally
            Select_running:= False;
            end;
     cOnde.blSelection:= _bl;
     cOnde.Centre( _bl.t * SecsPerDay);
     Place_Curseur( _bl.t * SecsPerDay);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

procedure TfTiming_Preparation.Charge_Fichier( _NomFichier: String);
var
   sError: String;
begin
     if not uhAudio_Bibliotheques_chargees( sError)
     then
         begin
         ShowMessage( sError);
         exit;
         end;

     hAudio.Arrete;
     Annule_Calcul;
     hAudio.NomFichier:= _NomFichier;
     Ecrit_Dernier_Fichier( _NomFichier);
     lFichier.Caption:= _NomFichier+' : calcul de la forme d''onde...';
     Calcul:= TOnde_Calcul.Create( _NomFichier, @Calcul_Fin);
     tPosition.Enabled:= True;
end;

procedure TfTiming_Preparation.Annule_Calcul;
begin
     if nil = Calcul
     then
         exit;
     Calcul.Terminate;
     Calcul.WaitFor;
     FreeAndNil( Calcul);
end;

procedure TfTiming_Preparation.Calcul_Fin( _Onde: TOnde; _sError: String);
begin
     cOnde.Onde:= nil;
     FreeAndNil( Onde);
     Onde:= _Onde;
     cOnde.Onde:= Onde;
     if '' <> _sError
     then
         ShowMessage( _sError);
     lFichier.Caption:= hAudio.NomFichier+' ('+Format_Temps( Onde.Duree)+')';
     sbOnde_from_cOnde;
     cOnde.Invalidate;
end;

procedure TfTiming_Preparation.bLectureClick(Sender: TObject);
begin
     Lecture_Bascule;
end;

procedure TfTiming_Preparation.Lecture_Bascule;
var
   Depuis: Double;
begin
     if hAudio.En_lecture
     then
         begin
         hAudio.Arrete;
         exit;
         end;

     Depuis:= cOnde.Curseur;
     if cbCalage.Checked
     then
         begin
         //calage au clavier : on démarre 2 s avant l'attaque repérée
         tReference:= cOnde.Curseur;
         Depuis:= tReference - 2;
         if Depuis < 0
         then
             Depuis:= 0;
         end;
     if not hAudio.Joue( Depuis)
     then
         ShowMessage( hAudio.sError);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

procedure TfTiming_Preparation.Place_Curseur( _t: Double);
begin
     if _t < 0
     then
         _t:= 0;
     cOnde.Curseur:= _t;
     hAudio.Deplace( _t);
     lPosition_from_Curseur;
end;

procedure TfTiming_Preparation.lPosition_from_Curseur;
begin
     lPosition.Caption:= Format_Temps( cOnde.Curseur);
end;

procedure TfTiming_Preparation.tPositionTimer(Sender: TObject);
begin
     if hAudio.En_lecture
     then
         begin
         cOnde.Curseur:= hAudio.Position;
         cOnde.Suit_Curseur;
         bLecture.Caption:= 'Arrêt (Espace)';
         lCorrection_from_Correction;
         end
     else
         bLecture.Caption:= 'Lecture (Espace)';
     lPosition_from_Curseur;
     Suit_Timing;
end;

//dernier timing dont le tick est atteint, et celui qui le précède
//(recherche linéaire : la liste peut être désordonnée après un déplacement de tick)
procedure TfTiming_Preparation.Timing_from_t( _t: Double; out _bl, _blPrecedent: TblTiming);
var
   i: Integer;
   bl: TblTiming;
begin
     _bl         := nil;
     _blPrecedent:= nil;
     for i:= 0 to poolTiming.slFiltre.Count-1
     do
       begin
       bl:= blTiming_from_sl( poolTiming.slFiltre, i);
       if (nil = bl) or (bl.t * SecsPerDay > _t)
       then
           continue;
       if (nil = _bl) or (bl.t > _bl.t)
       then
           begin
           _blPrecedent:= _bl;
           _bl:= bl;
           end
       else if (nil = _blPrecedent) or (bl.t > _blPrecedent.t)
       then
           _blPrecedent:= bl;
       end;
end;

procedure TfTiming_Preparation.Suit_Timing;
var
   bl, blPrecedent: TblTiming;
begin
     Timing_from_t( cOnde.Curseur, bl, blPrecedent);
     if bl = blCourant
     then
         exit;
     blCourant:= bl;
     fPlay._from( bl, blPrecedent);
     dsbTiming_from_Courant;
end;

procedure TfTiming_Preparation.dsbTiming_from_Courant;
begin
     if nil = blCourant
     then
         exit;
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        dsbTiming.Index:= poolTiming.slFiltre.IndexOfObject( blCourant);
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming_Preparation.cOndeClic( _t: Double);
begin
     if cbCalage.Checked and hAudio.En_lecture
     then
         Cale( _t)
     else
         Place_Curseur( _t);
end;

procedure TfTiming_Preparation.Cale( _t: Double);
begin
     hAudio.Cale( _t);
     Ecrit_Ajustement( hAudio.Ajustement);
     lCorrection_from_Correction;
     cbCalage.Checked:= False;
end;

procedure TfTiming_Preparation.lCorrection_from_Correction;
begin
     if hAudio.En_lecture
     then
         lCorrection.Caption:= Format( 'Latence : %.3f s (PortAudio %.3f + ajustement %.3f)',
                                       [hAudio.Correction, hAudio.Latence_PortAudio, hAudio.Ajustement])
     else
         lCorrection.Caption:= Format( 'Latence : PortAudio + ajustement %.3f s',
                                       [hAudio.Ajustement]);
end;

procedure TfTiming_Preparation.cOndeVue_Change( Sender: TObject);
begin
     sbOnde_from_cOnde;
end;

procedure TfTiming_Preparation.sbOnde_from_cOnde;
begin
     //unités de la barre de défilement : dixièmes de seconde
     sbOnde.Max        := Round( cOnde.Duree * 10) + 1;
     sbOnde.PageSize   := Round( cOnde.ClientWidth * cOnde.Echelle * 10);
     sbOnde.LargeChange:= sbOnde.PageSize;
     sbOnde.Position   := Round( cOnde.Debut * 10);
end;

procedure TfTiming_Preparation.sbOndeScroll( Sender: TObject;
                                             ScrollCode: TScrollCode;
                                             var ScrollPos: Integer
                                             );
begin
     cOnde.Debut:= ScrollPos / 10;
end;

procedure TfTiming_Preparation.Modifie_Tick( _bl: TblTiming; _t: Double);
begin
     if nil = _bl
     then
         exit;
     if _t < 0
     then
         _t:= 0;
     _bl.t:= _t / SecsPerDay;
     _bl.Save_to_database;
     dsbTiming.Invalidate;
     cOnde.Invalidate;
end;

procedure TfTiming_Preparation.cOndeTick_Deplace( _bl: TblTiming; _t: Double);
begin
     Modifie_Tick( _bl, _t);
end;

procedure TfTiming_Preparation.bTick_iciClick(Sender: TObject);
begin
     Modifie_Tick( cOnde.blSelection, cOnde.Curseur);
end;

procedure TfTiming_Preparation.cbSmartphoneChange(Sender: TObject);
begin
     fPlay_from_cbSmartphone;
     Ecrit_Smartphone( cbSmartphone.Checked);
end;

procedure TfTiming_Preparation.fPlay_from_cbSmartphone;
begin
     if cbSmartphone.Checked
     then
         fPlay.Format_affichage:= fpf_Smartphone
     else
         fPlay.Format_affichage:= fpf_Zoom;
end;

procedure TfTiming_Preparation.dsbTimingSelect(Sender: TObject);
var
   bl: TblTiming;
begin
     if Select_running
     then
         exit;

     dsbTiming.Get_bl( bl);
     if nil = bl
     then
         exit;
     cOnde.blSelection:= bl;
     cOnde.Centre( bl.t * SecsPerDay);
     Place_Curseur( bl.t * SecsPerDay);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

procedure TfTiming_Preparation.FormKeyDown( Sender: TObject; var Key: Word; Shift: TShiftState);
var
   Pas: Double;
begin
     if ssShift in Shift
     then
         Pas:= 0.1
     else
         Pas:= 0.01;
     case Key
     of
       VK_SPACE:
         Lecture_Bascule;
       VK_RETURN:
         bTick_ici.Click;
       VK_LEFT:
         Place_Curseur( cOnde.Curseur - Pas);
       VK_RIGHT:
         Place_Curseur( cOnde.Curseur + Pas);
       VK_C:
         if cbCalage.Checked and hAudio.En_lecture
         then
             Cale( tReference);
       else
         exit;
       end;
     Key:= 0;
end;

//Configuration dans etc/_Configuration.ini, à côté de l'exécutable (uEXE_INI)
const
     inis_Preparation= 'Preparation';

function TfTiming_Preparation.Lit_Dernier_Fichier: String;
begin
     Result:= EXE_INI.ReadString( inis_Preparation, 'Fichier_audio', '');
end;

procedure TfTiming_Preparation.Ecrit_Dernier_Fichier( _NomFichier: String);
begin
     EXE_INI.WriteString( inis_Preparation, 'Fichier_audio', _NomFichier);
end;

function TfTiming_Preparation.Lit_Ajustement: Double;
begin
     Result:= EXE_INI.ReadFloat( inis_Preparation, 'Ajustement_latence', 0);
end;

procedure TfTiming_Preparation.Ecrit_Ajustement( _Ajustement: Double);
begin
     EXE_INI.WriteFloat( inis_Preparation, 'Ajustement_latence', _Ajustement);
end;

function TfTiming_Preparation.Lit_Smartphone: Boolean;
begin
     Result:= EXE_INI.ReadBool( inis_Preparation, 'Video_smartphone', False);
end;

procedure TfTiming_Preparation.Ecrit_Smartphone( _Smartphone: Boolean);
begin
     EXE_INI.WriteBool( inis_Preparation, 'Video_smartphone', _Smartphone);
end;

initialization
              Clean_Create ( FfTiming_Preparation, TfTiming_Preparation);
finalization
              Clean_Destroy( FfTiming_Preparation);
end.
