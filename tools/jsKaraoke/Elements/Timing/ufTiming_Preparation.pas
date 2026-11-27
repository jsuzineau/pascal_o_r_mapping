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
    ublTiming,
    upoolTiming,
    udkTiming_display,
    uOnde,
    ucOnde,
    uhAudio,
 Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
 LCLType, IniFiles, ucDockableScrollbox;

type

 { TfTiming_Preparation }

 TfTiming_Preparation
 =
  class(TForm)
  bLecture: TButton;
  bOuvrir: TButton;
  bTick_ici: TButton;
  cbCalage: TCheckBox;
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
  procedure bTick_iciClick(Sender: TObject);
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
    procedure Cale( _t: Double);
    procedure lCorrection_from_Correction;
  //Ticks
  private
    procedure Modifie_Tick( _bl: TblTiming; _t: Double);
    procedure cOndeTick_Deplace( _bl: TblTiming; _t: Double);
  //Configuration
  private
    function  Fichier_Configuration: String;
    function  Lit_Dernier_Fichier: String;
    procedure Ecrit_Dernier_Fichier( _NomFichier: String);
    function  Lit_Correction: Double;
    procedure Ecrit_Correction( _Correction: Double);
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
     Show;

     hAudio.Correction:= Lit_Correction;
     lCorrection_from_Correction;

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
begin
     if hAudio.En_lecture
     then
         hAudio.Arrete
     else if not hAudio.Joue( cOnde.Curseur)
     then
         ShowMessage( hAudio.sError);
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
         end
     else
         bLecture.Caption:= 'Lecture (Espace)';
     lPosition_from_Curseur;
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
     Ecrit_Correction( hAudio.Correction);
     lCorrection_from_Correction;
     cbCalage.Checked:= False;
end;

procedure TfTiming_Preparation.lCorrection_from_Correction;
begin
     lCorrection.Caption:= Format( 'Latence : %.3f s', [hAudio.Correction]);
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

procedure TfTiming_Preparation.dsbTimingSelect(Sender: TObject);
var
   bl: TblTiming;
begin
     dsbTiming.Get_bl( bl);
     if nil = bl
     then
         exit;
     cOnde.blSelection:= bl;
     cOnde.Centre( bl.t * SecsPerDay);
     Place_Curseur( bl.t * SecsPerDay);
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
       else
         exit;
       end;
     Key:= 0;
end;

function TfTiming_Preparation.Fichier_Configuration: String;
begin
     Result:= GetAppConfigFile( False);
     ForceDirectories( ExtractFilePath( Result));
end;

function TfTiming_Preparation.Lit_Dernier_Fichier: String;
var
   ini: TIniFile;
begin
     ini:= TIniFile.Create( Fichier_Configuration);
     try
        Result:= ini.ReadString( 'Preparation', 'Fichier_audio', '');
     finally
            FreeAndNil( ini);
            end;
end;

procedure TfTiming_Preparation.Ecrit_Dernier_Fichier( _NomFichier: String);
var
   ini: TIniFile;
begin
     ini:= TIniFile.Create( Fichier_Configuration);
     try
        ini.WriteString( 'Preparation', 'Fichier_audio', _NomFichier);
     finally
            FreeAndNil( ini);
            end;
end;

function TfTiming_Preparation.Lit_Correction: Double;
var
   ini: TIniFile;
begin
     ini:= TIniFile.Create( Fichier_Configuration);
     try
        Result:= ini.ReadFloat( 'Preparation', 'Correction_latence', 0);
     finally
            FreeAndNil( ini);
            end;
end;

procedure TfTiming_Preparation.Ecrit_Correction( _Correction: Double);
var
   ini: TIniFile;
begin
     ini:= TIniFile.Create( Fichier_Configuration);
     try
        ini.WriteFloat( 'Preparation', 'Correction_latence', _Correction);
     finally
            FreeAndNil( ini);
            end;
end;

initialization
              Clean_Create ( FfTiming_Preparation, TfTiming_Preparation);
finalization
              Clean_Destroy( FfTiming_Preparation);
end.
