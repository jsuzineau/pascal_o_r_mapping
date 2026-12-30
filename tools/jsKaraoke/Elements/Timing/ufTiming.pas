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
   bRecord: TButton;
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
   cbTiming_modifiable: TCheckBox;
    dsb: TDockableScrollbox;
    dsbTiming: TDockableScrollbox;
    Label3: TLabel;
    lFichier_Audio: TLabel;
    lMorceau: TLabel;
    lPosition: TLabel;
    lStart: TLabel;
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
    procedure bRecordClick(Sender: TObject);
    procedure bSuivantClick(Sender: TObject);
    procedure cbMorceauSelect(Sender: TObject);
    procedure cbSelect(Sender: TObject);
    procedure cbTiming_modifiableChange(Sender: TObject);
    procedure cJaugeDeplace(_t: TDateTime);
    procedure dsbSelect(Sender: TObject);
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
  //Texte
  private
    blTexte: TblTexte;
    procedure _from_Texte;
  //Select
  private
    Select_running: Boolean;
  //Lecture
  private
    hLecture: ThLecture;
    Hauteur_police_normale: Integer; //0 si la police n'est pas réduite
    procedure lStart_from_Start;
    procedure hLecturePlace( _bl, _blOld: TblTiming);
    procedure Listes_from_( _bl: TblTiming);
    procedure Cas_particulier_420( _bl: TblTiming);
  //Fichier audio
  private
    hFichier_Audio: ThFichier_Audio;
    procedure hFichier_AudioLibere( Sender: TObject);
    procedure hFichier_AudioChange( Sender: TObject);
    procedure Texte_debut;
    function Efface_Timings: Boolean;
  //Liste des timings
  private
    dsbTiming_Count: Integer; //nombre de timings affichés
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
  //Timing modifiable
  private
    procedure _from_cbTiming_modifiable;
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
     //Pascal_uf_pc_initialisation_pas_Aggregation
     Select_running:= False;
     Hauteur_police_normale:= 0;
     dsbTiming_Count:= 0;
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

procedure TfTiming.dsbSelect(Sender: TObject);
var
   iDockable: Integer;
   dk: TDockable;
begin
     if not cbTiming_modifiable.Checked
     then
         exit;

     if Select_running
     then
         exit;

     try
        Select_running:= True;
        dsb.Get_bl( blTexte);
        _from_Texte;
        dsb.Center_Index_Visible( dsb.Index);
        iDockable:= dsb.iDockable_from_Index( dsb.Index);
        dsb.Get_Dockable( iDockable, dk);
        if Assigned( dk)
        then
            dk.Do_DockableScrollbox_Selection;

        hLecture.Enregistre( blTexte);
        //dsbTiming est mise à jour au Play : trop lent ici, les ticks seraient décalés
     finally
            Select_running:= False;
            end;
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
     lStart_from_Start;
     _from_Position;
end;

procedure TfTiming._from_Position;
begin
     cJauge.Enabled := not hLecture.Enregistrement;
     bDebut.Enabled := not hLecture.Enregistrement;
     bPause.Enabled := not hLecture.Enregistrement;
     cJauge.Duree   := hLecture.Duree;
     cJauge.Position:= hLecture.Temps;
     lPosition.Caption:=  FormatDateTime( 'hh:nn:ss', hLecture.Temps)
                         +' / '
                         +FormatDateTime( 'hh:nn:ss', hLecture.Duree);
     bPause.Caption
     :=
       IfThen( hLecture.En_cours or (hLecture.Temps = 0), 'Pause', 'Continue');
     cbMorceau_from_Position;
     cbFichier_Audio.Enabled:= not hLecture.Enregistrement;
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
     Actif:= (i >= 0) and not hLecture.Enregistrement;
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

procedure TfTiming.lStart_from_Start;
begin
     lStart.Caption:= FormatDateTime( 'hh:nn:ss', hLecture.Start);
end;

procedure TfTiming.aPlusExecute(Sender: TObject);
begin
     hLecture.Decale( (1/3600)/24);
     lStart_from_Start;
end;

procedure TfTiming.aMoinsExecute(Sender: TObject);
begin
     hLecture.Decale( -(1/3600)/24);
     lStart_from_Start;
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
     lStart_from_Start;
     _from_Position;
end;

procedure TfTiming.bRecordClick(Sender: TObject);
begin
     if not Efface_Timings
     then
         exit;
     hLecture.Enregistrement_Demarre;
     lStart_from_Start;
end;

//les timings du fichier audio courant vont être détruits
procedure TfTiming.hFichier_AudioLibere( Sender: TObject);
begin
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
        Select_running:= True; //pour désactiver TfTiming.dsbSelect(Sender: TObject);
        dsb.Index:= poolTexte.slFiltre.IndexOfObject( poolTexte.Get( bl.Texte_id_debut));
     finally
            Select_running:= False;
            end;
end;

//avant un enregistrement, seulement pour le fichier audio courant
function TfTiming.Efface_Timings: Boolean;
var
   bl: TblFichier_Audio;
begin
     bl:= Fichier_Audio_Courant;
     Result:= Assigned( bl);
     if not Result
     then
         exit;
     if poolTiming.slFiltre.Count > 0
     then
         Result
         :=
           mrYes
           =
           MessageDlg( Format( 'Enregistrer à nouveau « %s » ?'#13#10
                               +'Ses %d temps actuels seront effacés.',
                               [bl.Libelle, poolTiming.slFiltre.Count]),
                       mtConfirmation, [mbYes, mbNo], 0);
     if Result
     then
         poolTiming.Vide_Fichier_Audio;
end;

procedure TfTiming.dsbTiming_from_pool;
begin
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        poolTiming.TrierFiltre;
        dsbTiming.sl:= nil;
        dsbTiming.sl:= poolTiming.slFiltre;
        dsbTiming_Count:= poolTiming.slFiltre.Count;
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming.cbSelect(Sender: TObject);
begin
     udkTexte_display_1_Field:= cb.Text;
end;

procedure TfTiming.cbTiming_modifiableChange(Sender: TObject);
begin
     _from_cbTiming_modifiable;
end;

procedure TfTiming._from_cbTiming_modifiable;
begin
     udkTiming_display_Modifiable:= cbTiming_modifiable.Checked;
     //pTop.AutoSize: la deuxième ligne disparaît avec ses contrôles
     bRecord.Visible:= udkTiming_display_Modifiable;
     Label3 .Visible:= udkTiming_display_Modifiable;
     lStart .Visible:= udkTiming_display_Modifiable;
end;

procedure TfTiming.fPlayShow;
begin
     Caption:= Format( '%s: fPlay - %d x %d',[ClassName,fPlay.ClientWidth,fPlay.ClientHeight]);
end;

procedure TfTiming.bPlayClick(Sender: TObject);
begin
     if dsbTiming_Count <> poolTiming.slFiltre.Count
     then
         dsbTiming_from_pool;
     hLecture.Demarre;
     lStart_from_Start;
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
        Select_running:= True; //pour désactiver TfTiming.dsbSelect(Sender: TObject);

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
     _from_cbTiming_modifiable;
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

procedure TfTiming._from_Texte;
begin
     Champs_Affecte( blTexte,[ ]);//laissé vide pour l'instant

     //Pascal_uf_pc_charge_pas_Aggregation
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
