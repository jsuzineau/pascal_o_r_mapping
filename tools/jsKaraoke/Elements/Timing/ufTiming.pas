unit ufTiming;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2024 Jean SUZINEAU - MARS42                                       |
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

interface

uses
    uClean,
    uChamps,
    uDataUtilsU,
    uBatpro_Ligne,
    ublTexte,
    ublTiming,

    uPool,
    upoolTexte,
    upoolTiming,

    uhLecture,
    uhMorceaux,
    ublFichier_Audio,
    uhFichier_Audio,

    //Pascal_uf_pc_uses_pas_aggregation

    uDockable,
    udkTexte_display_1,
    udkTexte_display_3,
    udkTiming_display,
    ufPlay,
    ucDockableScrollbox,
    ucJauge_Temps,
  Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, DBCtrls, Grids, DBGrids, ActnList, StdCtrls, ComCtrls, Buttons,
  ExtCtrls, DB,StrUtils,Math;

type

 { TfTiming }

 TfTiming
 =
  class(TForm)
   aMoins: TAction;
   aPlus: TAction;
   al: TActionList;
   bDebut: TButton;
   bPlay: TButton;
   bfPlay: TButton;
   bPause: TButton;
   bPrecedent: TButton;
   bSuivant: TButton;
   bFin: TButton;
   cbAccrocher_Timing: TCheckBox;
   cb: TComboBox;
   cbFichier_Audio: TComboBox;
   cbMorceau: TComboBox;
   cJauge: TcJauge_Temps;
    dsb: TDockableScrollbox;
    dsbTiming: TDockableScrollbox;
    lFichier_Audio: TLabel;
    lMorceau: TLabel;
    lPosition: TLabel;
    Panel1: TPanel;
    pJauge: TPanel;
    pFichier_Audio: TPanel;
    pMorceau: TPanel;
    pTop: TPanel;
    Panel4: TPanel;
    Splitter2: TSplitter;
    tPosition: TTimer;
    tShow: TTimer;
    procedure aMoinsExecute(Sender: TObject);
    procedure aPlusExecute(Sender: TObject);
    procedure bDebutClick(Sender: TObject);
    procedure bFinClick(Sender: TObject);
    procedure bfPlayClick(Sender: TObject);
    procedure bPauseClick(Sender: TObject);
    procedure bPlayClick(Sender: TObject);
    procedure bPrecedentClick(Sender: TObject);
    procedure bSuivantClick(Sender: TObject);
    procedure cbMorceauSelect(Sender: TObject);
    procedure cbSelect(Sender: TObject);
    procedure cJaugeDeplace(_t: TDateTime);
    procedure dsbTimingSelect(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure tPositionTimer(Sender: TObject);
    procedure tShowTimer(Sender: TObject);
  public
    { Déclarations publiques }
    pool: TpoolTexte;
    function Execute: Boolean;
  //Rafraichissement
  protected
    procedure _from_pool;
  //Select
  private
    Select_running: Boolean;
  //Lecture
  private
    hLecture: ThLecture;
    Hauteur_police_normale: Integer; //0 si la police n'est pas réduite
    procedure hLecturePlace( _bl, _blOld: TblTiming);
    procedure Listes_from_( _bl: TblTiming);
    procedure Cas_particulier_420( _bl: TblTiming);
  //Fichier audio
  private
    hFichier_Audio: ThFichier_Audio;
    procedure hFichier_AudioLibere( Sender: TObject);
    procedure hFichier_AudioChange( Sender: TObject);
    procedure Texte_debut;
  //Liste des timings
  private
    procedure dsbTiming_from_pool;
  //Jauge de position dans toute la durée
  private
    procedure Va_a( _t: TDateTime);
    procedure _from_Position;
  //Morceaux
  private
    procedure hLectureCharge( Sender: TObject);
    procedure Va_a_Morceau( _i: Integer);
    procedure cbMorceau_from_Position;
  //fPlay
  private
    procedure fPlayShow;
  end;

function fTiming: TfTiming;

implementation

{$R *.lfm}

var
   FfTiming: TfTiming;

function fTiming: TfTiming;
begin
     Clean_Get( Result, FfTiming, TfTiming);
end;

{ TfTiming }

procedure TfTiming.FormCreate(Sender: TObject);
begin
     pool:= poolTexte;
     inherited;
     dsb.Classe_dockable:= TdkTexte_display_1;//TdkTexte_display_3;
     dsb.Classe_Elements:= TblTexte;
     dsbTiming.Classe_dockable:= TdkTiming_display;
     dsbTiming.Classe_Elements:= TblTiming;
     dsbTiming.Caption:= ''; //visible quand la liste est vide
     dsbTiming._LectureSeule:= True; //les timings se modifient dans TfTiming_Preparation
     //Pascal_uf_pc_initialisation_pas_Aggregation
     Select_running:= False;
     Hauteur_police_normale:= 0;
     hLecture:= ThLecture.Create;
     hLecture.OnPlace := @hLecturePlace;
     hLecture.OnCharge:= @hLectureCharge;
     hFichier_Audio:= ThFichier_Audio.Create( cbFichier_Audio);
     hFichier_Audio.OnLibere:= @hFichier_AudioLibere;
     hFichier_Audio.OnChange:= @hFichier_AudioChange;
     fPlay.pOnShow:= @fPlayShow;
end;

procedure TfTiming.FormDestroy(Sender: TObject);
begin
     tPosition.Enabled:= False;
     FreeAndNil( hFichier_Audio);
     FreeAndNil( hLecture);
     inherited;
end;

procedure TfTiming.dsbTimingSelect(Sender: TObject);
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

     Va_a( bl.t);
end;

procedure TfTiming.cJaugeDeplace(_t: TDateTime);
begin
     Va_a( _t);
end;

procedure TfTiming.Va_a( _t: TDateTime);
begin
     hLecture.Va_a( _t);
     _from_Position;
end;

procedure TfTiming._from_Position;
begin
     cJauge.Duree   := hLecture.Duree;
     cJauge.Position:= hLecture.Temps;
     lPosition.Caption:=  FormatDateTime( 'hh:nn:ss', hLecture.Temps)
                         +' / '
                         +FormatDateTime( 'hh:nn:ss', hLecture.Duree);
     bPause.Caption
     :=
       IfThen( hLecture.En_cours or (hLecture.Temps = 0), 'Pause', 'Continue');
     cbMorceau_from_Position;
     cbFichier_Audio.Enabled:= not Fichier_Audio_Verrouille;
end;

//table des matières: liste déroulante et taquets de la jauge
procedure TfTiming.hLectureCharge( Sender: TObject);
var
   i: Integer;
   M: TMorceau;
begin
     cJauge.Taquets_Vide;
     cbMorceau.Items.BeginUpdate;
     try
        cbMorceau.Items.Clear;
        for i:= 0 to hLecture.Morceaux.Count-1
        do
          begin
          M:= hLecture.Morceaux[i];
          cJauge.Taquets_Ajoute( M.t, M.Titre);
          cbMorceau.Items.Add( FormatDateTime( 'hh:nn:ss', M.t)+'  '+M.Titre);
          end;
     finally
            cbMorceau.Items.EndUpdate;
            end;
     cbMorceau_from_Position;
end;

procedure TfTiming.Va_a_Morceau( _i: Integer);
begin
     if (_i < 0) or (_i >= hLecture.Morceaux.Count)
     then
         exit;
     Va_a( hLecture.Morceaux[ _i].t);
end;

procedure TfTiming.cbMorceau_from_Position;
var
   i: Integer;
   Actif: Boolean;
begin
     i:= hLecture.Morceaux.Index_from_t( hLecture.Temps);
     Actif:= i >= 0;
     cbMorceau .Enabled:= Actif;
     bPrecedent.Enabled:= Actif;
     bSuivant  .Enabled:= Actif and (i < hLecture.Morceaux.Count-1);

     if cbMorceau.DroppedDown //choix en cours
     then
         exit;
     if cbMorceau.ItemIndex <> i
     then
         cbMorceau.ItemIndex:= i;
end;

procedure TfTiming.cbMorceauSelect(Sender: TObject);
begin
     Va_a_Morceau( cbMorceau.ItemIndex);
end;

procedure TfTiming.bPrecedentClick(Sender: TObject);
begin
     Va_a_Morceau( hLecture.Morceaux.Precedent_from_t( hLecture.Temps));
end;

procedure TfTiming.bSuivantClick(Sender: TObject);
begin
     Va_a_Morceau( hLecture.Morceaux.Index_from_t( hLecture.Temps)+1);
end;

procedure TfTiming.tPositionTimer(Sender: TObject);
begin
     _from_Position;
end;

procedure TfTiming.bDebutClick(Sender: TObject);
begin
     Va_a( 0);
end;

procedure TfTiming.aPlusExecute(Sender: TObject);
begin
     hLecture.Decale( (1/3600)/24);
end;

procedure TfTiming.aMoinsExecute(Sender: TObject);
begin
     hLecture.Decale( -(1/3600)/24);
end;

procedure TfTiming.bFinClick(Sender: TObject);
begin
     dsbTiming.Goto_Dernier;
end;

procedure TfTiming.bfPlayClick(Sender: TObject);
begin
     fPlay.Show;
     fPlayShow;
end;

procedure TfTiming.bPauseClick(Sender: TObject);
begin
     hLecture.Pause_Continue;
     _from_Position;
end;

//les timings du fichier audio courant vont être détruits
procedure TfTiming.hFichier_AudioLibere( Sender: TObject);
begin
     hLecture.Libere;
     dsbTiming.sl:= nil;
end;

procedure TfTiming.hFichier_AudioChange( Sender: TObject);
begin
     if nil = fPlay //démarrage de l'application, Execute fera le nécessaire
     then
         exit;
     fPlay._from( nil, nil);
     dsbTiming.sl:= nil;
     dsbTiming_from_pool;
     Texte_debut;
     hLecture.Reinitialise;
     _from_Position;
end;

//montre dans la liste le premier texte du fichier audio
procedure TfTiming.Texte_debut;
var
   bl: TblFichier_Audio;
begin
     bl:= Fichier_Audio_Courant;
     if nil = bl
     then
         exit;
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        dsb.Index:= poolTexte.slFiltre.IndexOfObject( poolTexte.Get( bl.Texte_id_debut));
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming.dsbTiming_from_pool;
begin
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        poolTiming.TrierFiltre;
        dsbTiming.sl:= nil;
        dsbTiming.sl:= poolTiming.slFiltre;
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming.cbSelect(Sender: TObject);
begin
     udkTexte_display_1_Field:= cb.Text;
end;

procedure TfTiming.fPlayShow;
begin
     Caption:= Format( '%s: fPlay - %d x %d',[ClassName,fPlay.ClientWidth,fPlay.ClientHeight]);
end;

procedure TfTiming.bPlayClick(Sender: TObject);
begin
     hLecture.Demarre;
end;

procedure TfTiming.hLecturePlace( _bl, _blOld: TblTiming);
begin
     fPlay._from( _bl, _blOld);
     Cas_particulier_420( _bl);

     if cJauge.Glisse //listes trop lentes à redessiner, mises à jour au relâchement
     then
         exit;
     Listes_from_( _bl);
end;

procedure TfTiming.Listes_from_( _bl: TblTiming);
begin
     try
        Select_running:= True; //pour désactiver dsbTimingSelect

        dsb.Index:= poolTexte.slFiltre.IndexOfObject( _bl.Texte_bl);

        if cbAccrocher_Timing.Checked
        then
            dsbTiming.Index:= poolTiming.slFiltre.IndexOfObject( _bl);
     finally
            Select_running:= False;
            end;
end;

//Texte non lié à l'audio, à traiter plus tard de façon séparée
procedure TfTiming.Cas_particulier_420( _bl: TblTiming);
  procedure Police( _Hauteur: Integer);
  begin
       fPlay.mCyrillique      .Font.Height:= _Hauteur;
       fPlay.mFrancais        .Font.Height:= _Hauteur;
       fPlay.mTranslitteration.Font.Height:= _Hauteur;
  end;
begin
     if _bl.Texte_id = 420
     then
         begin
         if 0 = Hauteur_police_normale
         then
             Hauteur_police_normale:= fPlay.mCyrillique.Font.Height;
         fPlay.mCyrillique      .Font.Size:= 20;
         fPlay.mFrancais        .Font.Size:= 20;
         fPlay.mTranslitteration.Font.Size:= 20;
         end
     else if 0 <> Hauteur_police_normale
     then
         begin
         Police( Hauteur_police_normale);
         Hauteur_police_normale:= 0;
         end;
end;

function TfTiming.Execute: Boolean;
begin
     pool.ToutCharger;
     _from_pool;

     poolTiming.ToutCharger;
     dsbTiming_from_pool;
     hFichier_Audio._from_pool;
     Texte_debut;
     Result:= True;

     fPlay.Format_affichage:= fpf_Zoom; //caméra virtuelle Zoom
     hLecture.Initialise;
     _from_Position;
     tPosition.Enabled:= True;

     Show;
     bfPlay.Click;
end;

procedure TfTiming._from_pool;
begin
     dsb.sl:= pool.slFiltre;
     //dsb.sl:= pool.T;
end;

procedure TfTiming.FormShow(Sender: TObject);
begin
     tShow.Enabled:= True;
end;

procedure TfTiming.tShowTimer(Sender: TObject);
begin
     tShow.Enabled:= False;
     _from_pool;
     Left:= 0;

end;

initialization
              Clean_Create ( FfTiming, TfTiming);
finalization
              Clean_Destroy( FfTiming);
end.
